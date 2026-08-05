using System.Globalization;
using System.Text;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Pmd.Web.Services;

namespace Pmd.Web.Controllers.Api;

/// <summary>
/// "Improve user productivity": the shift report a supervisor used to rebuild by
/// hand in Excel, as one click. Same service call as the dashboard, different
/// representation -- that is the whole point of keeping logic out of controllers.
/// </summary>
[ApiController]
[Route("api/export")]
[Authorize]
public class ExportController : ControllerBase
{
    private readonly IProductionService _production;

    public ExportController(IProductionService production) => _production = production;

    // GET /api/export/production.csv
    [HttpGet("production.csv")]
    public async Task<IActionResult> ExportProduction()
    {
        var lines = await _production.GetLineStatusAsync();
        var csv = new StringBuilder();

        csv.AppendLine("Code,Name,TargetUnitsPerHour,UnitsProduced,ScrapUnits,YieldPercent,EnergyKwh,EnergyPerUnit,WaterM3,EmissionsKg,AlertCount");

        foreach (var line in lines)
        {
            csv.AppendLine(string.Join(',', new[]
            {
                line.Code,
                Quote(line.Name),
                line.TargetUnitsPerHour.ToString(CultureInfo.InvariantCulture),
                line.UnitsProduced.ToString(CultureInfo.InvariantCulture),
                line.ScrapUnits.ToString(CultureInfo.InvariantCulture),
                line.YieldPercent.ToString("F2", CultureInfo.InvariantCulture),
                line.EnergyKwh.ToString("F2", CultureInfo.InvariantCulture),
                line.EnergyPerUnit.ToString("F4", CultureInfo.InvariantCulture),
                line.WaterM3.ToString("F2", CultureInfo.InvariantCulture),
                line.EmissionsKg.ToString("F2", CultureInfo.InvariantCulture),
                line.AlertCount.ToString(CultureInfo.InvariantCulture)
            }));
        }

        return File(Encoding.UTF8.GetBytes(csv.ToString()), "text/csv", "production-shift-report.csv");
    }

    private static string Quote(string value) => $"\"{value.Replace("\"", "\"\"")}\"";
}
