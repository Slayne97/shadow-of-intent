using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Pmd.Web.Services;

namespace Pmd.Web.Controllers.Api;

/// <summary>
/// Web API half of the app: returns JSON, never HTML.
/// Note it inherits ControllerBase (no view support) rather than Controller.
/// </summary>
[ApiController]
[Route("api/lines")]
[Authorize]
public class LinesController : ControllerBase
{
    private readonly IProductionService _production;

    public LinesController(IProductionService production) => _production = production;

    // GET /api/lines
    [HttpGet]
    public async Task<IActionResult> GetAll() =>
        Ok(await _production.GetLineStatusAsync());

    // GET /api/lines/3/readings?topN=8
    [HttpGet("{lineId:int}/readings")]
    public async Task<IActionResult> GetReadings(int lineId, int topN = 8) =>
        Ok(await _production.GetReadingsAsync(lineId, topN));

    // GET /api/lines/3/scrap
    [HttpGet("{lineId:int}/scrap")]
    public async Task<IActionResult> GetScrapBreakdown(int lineId) =>
        Ok(await _production.GetScrapBreakdownAsync(lineId));
}
