using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Pmd.Web.Services;

namespace Pmd.Web.Controllers.Api;

[ApiController]
[Route("api/alerts")]
[Authorize]
public class AlertsController : ControllerBase
{
    private readonly ILineService _lines;

    public AlertsController(ILineService lines) => _lines = lines;

    // GET /api/alerts -- whatever AlertScannerService last wrote
    [HttpGet]
    public async Task<IActionResult> GetAll() =>
        Ok(await _lines.GetAlertsAsync());
}
