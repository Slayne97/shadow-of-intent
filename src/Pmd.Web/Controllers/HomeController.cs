using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Pmd.Web.Controllers;

/// <summary>
/// The MVC half of the app. It renders exactly one page: the shell that boots
/// AngularJS. Everything after that is API calls.
/// </summary>
[Authorize]
public class HomeController : Controller
{
    // Convention: HomeController.Index() answers GET / and GET /Home/Index,
    // and renders Views/Home/Index.cshtml. None of that is configured anywhere.
    public IActionResult Index() => View();
}
