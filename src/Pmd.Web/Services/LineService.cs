using Microsoft.EntityFrameworkCore;
using Pmd.Web.Data;
using Pmd.Web.Models;

namespace Pmd.Web.Services;

/// <summary>
/// Everything the app knows how to do with a production line: what it made, what
/// it scrapped, what it consumed, and whether it is inside its limits.
///
/// Controllers depend on this interface, never on the concrete class or on
/// AppDbContext -- that is the "dependency inversion" the CV bullet claims.
/// </summary>
public interface ILineService
{
    Task<List<LineStatus>> GetLineStatusAsync();
    Task<List<Reading>> GetReadingsAsync(int lineId, int topN);
    Task<List<ScrapBreakdown>> GetScrapBreakdownAsync(int lineId);
    Task<List<WasteStreamOption>> GetWasteStreamsAsync();
    Task<List<Alert>> GetAlertsAsync();
    Task LogScrapAsync(LogScrapRequest request, string loggedBy);
    Task ScanThresholdsAsync(CancellationToken cancellationToken = default);
}

public class LineService : ILineService
{
    private readonly AppDbContext _db;

    // Constructor injection: ASP.NET Core builds this for us. See Program.cs.
    public LineService(AppDbContext db) => _db = db;

    /// <summary>The dashboard. One row per active line.</summary>
    public Task<List<LineStatus>> GetLineStatusAsync() =>
        _db.LineStatus
           .FromSqlRaw("EXEC dbo.usp_GetLineStatus")
           .ToListAsync();

    /// <summary>
    /// Most recent readings for one line. Note this calls a table-valued
    /// FUNCTION, so it is used exactly like a table in the FROM clause.
    /// FromSqlInterpolated turns {lineId} into a real SQL parameter -- it is
    /// NOT string concatenation, so it cannot be SQL-injected.
    /// </summary>
    public Task<List<Reading>> GetReadingsAsync(int lineId, int topN) =>
        _db.Readings
           .FromSqlInterpolated($"SELECT * FROM dbo.fn_LineReadings({lineId}, {topN})")
           .ToListAsync();

    public Task<List<ScrapBreakdown>> GetScrapBreakdownAsync(int lineId) =>
        _db.ScrapBreakdown
           .FromSqlInterpolated($"EXEC dbo.usp_GetScrapBreakdown @LineId = {lineId}")
           .ToListAsync();

    // A plain lookup does not need a stored procedure. Procedures earn their
    // keep when there is logic (usp_LogScrap) or a join to get right (usp_GetLineStatus).
    public Task<List<WasteStreamOption>> GetWasteStreamsAsync() =>
        _db.WasteStreams
           .FromSqlRaw("SELECT WasteStreamId, Name, WasteClass, Uom FROM dbo.WasteStreams ORDER BY Name")
           .ToListAsync();

    public Task<List<Alert>> GetAlertsAsync() =>
        _db.Alerts
           .FromSqlRaw(@"SELECT l.Code, a.Metric, a.Value, a.Threshold, a.Message, a.RaisedAtUtc
                         FROM dbo.Alerts a
                         JOIN dbo.Lines  l ON l.LineId = a.LineId
                         ORDER BY l.Code, a.Metric")
           .ToListAsync();

    /// <summary>
    /// The only write in the app. All validation lives inside usp_LogScrap, so
    /// a second caller (a report, a job) cannot skip it.
    /// </summary>
    public async Task LogScrapAsync(LogScrapRequest request, string loggedBy)
    {
        var occurredAt = DateTime.Now;
        await _db.Database.ExecuteSqlInterpolatedAsync(
            $@"EXEC dbo.usp_LogScrap
                   @LineId        = {request.LineId},
                   @WasteStreamId = {request.WasteStreamId},
                   @Quantity      = {request.Quantity},
                   @ReasonCode    = {request.ReasonCode},
                   @LoggedBy      = {loggedBy},
                   @OccurredAt    = {occurredAt}");

        // Recompute alerts immediately so the dashboard is correct on the next
        // refresh instead of waiting for the background timer.
        await ScanThresholdsAsync();
    }

    public Task ScanThresholdsAsync(CancellationToken cancellationToken = default) =>
        _db.Database.ExecuteSqlRawAsync("EXEC dbo.usp_ScanThresholds", cancellationToken);
}
