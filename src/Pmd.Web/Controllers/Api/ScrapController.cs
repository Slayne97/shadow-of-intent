using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Pmd.Web.Models;
using Pmd.Web.Services;

namespace Pmd.Web.Controllers.Api;

[ApiController]
[Route("api/scrap")]
[Authorize]   // any signed-in role may log scrap
public class ScrapController : ControllerBase
{
    private readonly IProductionService _production;

    public ScrapController(IProductionService production) => _production = production;

    // GET /api/scrap/waste-streams  -- options for the form dropdown
    [HttpGet("waste-streams")]
    public async Task<IActionResult> GetWasteStreams() =>
        Ok(await _production.GetWasteStreamsAsync());

    // POST /api/scrap
    [HttpPost]
    public async Task<IActionResult> Log([FromBody] LogScrapRequest request)
    {
        try
        {
            await _production.LogScrapAsync(request, User.Identity?.Name ?? "unknown");
            return Ok(new { ok = true });
        }
        catch (SqlException ex) when (ex.Number >= 50001 && ex.Number <= 50004)
        {
            // These are the THROW codes raised inside usp_LogScrap. Turning them
            // into a 400 keeps the validation rules in one place -- the database.
            return BadRequest(new { error = ex.Message });
        }
    }
}
