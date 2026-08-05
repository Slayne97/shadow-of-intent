using Microsoft.EntityFrameworkCore;
using Pmd.Web.Models;

namespace Pmd.Web.Data;

/// <summary>
/// EF Core session with the database.
///
/// Deliberately unusual: there are no mapped tables here, only "keyless" result
/// shapes. This app reads through stored procedures and functions, so EF is used
/// as a materializer (row -> object) and a connection manager, not as a query
/// builder. That keeps the SQL in db/*.sql where a DBA can review it.
/// </summary>
public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    public DbSet<LineStatus> LineStatus => Set<LineStatus>();
    public DbSet<Reading> Readings => Set<Reading>();
    public DbSet<ScrapBreakdown> ScrapBreakdown => Set<ScrapBreakdown>();
    public DbSet<Alert> Alerts => Set<Alert>();
    public DbSet<WasteStreamOption> WasteStreams => Set<WasteStreamOption>();
    public DbSet<WasteSummary> WasteSummary => Set<WasteSummary>();
    public DbSet<EhsEvent> EhsEvents => Set<EhsEvent>();
    public DbSet<AppUser> Users => Set<AppUser>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        // HasNoKey = "this type is a query result, not a table row with an identity".
        // Without it EF demands a primary key and tries to track changes.
        modelBuilder.Entity<LineStatus>().HasNoKey();
        modelBuilder.Entity<Reading>().HasNoKey();
        modelBuilder.Entity<ScrapBreakdown>().HasNoKey();
        modelBuilder.Entity<Alert>().HasNoKey();
        modelBuilder.Entity<WasteStreamOption>().HasNoKey();
        modelBuilder.Entity<WasteSummary>().HasNoKey();
        modelBuilder.Entity<EhsEvent>().HasNoKey();
        modelBuilder.Entity<AppUser>().HasNoKey();

        // Silences EF's "no store type specified for decimal" warning at startup.
        foreach (var property in modelBuilder.Model.GetEntityTypes()
                     .SelectMany(t => t.GetProperties())
                     .Where(p => p.ClrType == typeof(decimal)))
        {
            property.SetPrecision(18);
            property.SetScale(4);
        }
    }
}

/// <summary>Login row. Lives here because nothing outside authentication uses it.</summary>
public class AppUser
{
    public string Username { get; set; } = "";
    public string Role { get; set; } = "";
}
