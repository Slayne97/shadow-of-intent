namespace Pmd.Web.Services;

/// <summary>
/// The "automate manual tasks" piece: instead of a supervisor reading meters and
/// deciding whether a line is out of limits, this runs usp_ScanThresholds on a
/// timer and rewrites dbo.Alerts.
///
/// A BackgroundService is a long-lived singleton, so it cannot take a scoped
/// AppDbContext in its constructor. It creates a scope per tick instead --
/// this is the standard pattern and the one thing people get wrong first.
///
/// Deliberately not a SQL Server Agent job: Agent does not exist on Azure SQL
/// Database, and keeping the schedule in the app makes the whole thing portable.
/// </summary>
public class AlertScannerService : BackgroundService
{
    private static readonly TimeSpan Interval = TimeSpan.FromSeconds(30);

    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<AlertScannerService> _logger;

    public AlertScannerService(IServiceScopeFactory scopeFactory, ILogger<AlertScannerService> logger)
    {
        _scopeFactory = scopeFactory;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(Interval);

        do
        {
            try
            {
                using var scope = _scopeFactory.CreateScope();
                var production = scope.ServiceProvider.GetRequiredService<IProductionService>();
                await production.ScanThresholdsAsync(stoppingToken);
                _logger.LogInformation("Threshold scan completed.");
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                // Never let a failed tick kill the loop -- e.g. the database is
                // still starting up when the app boots.
                _logger.LogWarning(ex, "Threshold scan failed; will retry.");
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }
}
