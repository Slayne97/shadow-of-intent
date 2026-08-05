using Microsoft.EntityFrameworkCore;
using Pmd.Web.Data;
using Pmd.Web.Models;

namespace Pmd.Web.Services;

/// <summary>
/// Environment, Health &amp; Safety reads (ISO 14001 waste register, ISO 45001 events).
/// Separate from IProductionService because a different role owns this screen.
/// </summary>
public interface IEhsService
{
    Task<List<WasteSummary>> GetWasteSummaryAsync();
    Task<List<EhsEvent>> GetEventsAsync();
}

public class EhsService : IEhsService
{
    private readonly AppDbContext _db;

    public EhsService(AppDbContext db) => _db = db;

    public Task<List<WasteSummary>> GetWasteSummaryAsync() =>
        _db.WasteSummary
           .FromSqlRaw("EXEC dbo.usp_GetWasteSummary")
           .ToListAsync();

    public Task<List<EhsEvent>> GetEventsAsync() =>
        _db.EhsEvents
           .FromSqlRaw(@"SELECT e.OccurredAt, l.Code, e.EventType, e.Severity, e.Description
                         FROM dbo.EhsEvents e
                         JOIN dbo.Lines     l ON l.LineId = e.LineId
                         ORDER BY e.OccurredAt DESC")
           .ToListAsync();
}
