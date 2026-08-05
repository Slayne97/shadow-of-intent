using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Pmd.Web.Services;

namespace Pmd.Web.Controllers.Api;

/// <summary>
/// The role-based access control demo: an Operator gets 403 here, a Supervisor
/// or EhsCoordinator gets the data. The check is the attribute -- there is no
/// "if role == ..." anywhere in the code.
/// </summary>
[ApiController]
[Route("api/ehs")]
[Authorize(Roles = "Supervisor,EhsCoordinator")]
public class EhsController : ControllerBase
{
    private readonly IEhsService _ehs;

    public EhsController(IEhsService ehs) => _ehs = ehs;

    // GET /api/ehs/waste
    [HttpGet("waste")]
    public async Task<IActionResult> GetWasteSummary() =>
        Ok(await _ehs.GetWasteSummaryAsync());

    // GET /api/ehs/events
    [HttpGet("events")]
    public async Task<IActionResult> GetEvents() =>
        Ok(await _ehs.GetEventsAsync());
}
