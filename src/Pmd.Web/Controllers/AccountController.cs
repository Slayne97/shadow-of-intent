using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Mvc;
using Pmd.Web.Services;

namespace Pmd.Web.Controllers;

/// <summary>
/// Classic server-rendered MVC: a form posts here, we set a cookie, we redirect.
/// No AngularJS involved -- kept this way on purpose so the two styles sit side
/// by side in one codebase.
/// </summary>
public class AccountController : Controller
{
    private readonly IUserService _users;

    public AccountController(IUserService users) => _users = users;

    [HttpGet]
    public IActionResult Login(string? returnUrl = null)
    {
        ViewBag.ReturnUrl = returnUrl;
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]   // blocks cross-site form posts; the token is in the form
    public async Task<IActionResult> Login(string username, string password, string? returnUrl = null)
    {
        var user = await _users.AuthenticateAsync(username ?? "", password ?? "");

        if (user is null)
        {
            ViewBag.Error = "Wrong username or password.";
            ViewBag.ReturnUrl = returnUrl;
            return View();
        }

        // Claims are the facts we assert about the caller. The Role claim is what
        // [Authorize(Roles = "...")] checks on every later request.
        var claims = new List<Claim>
        {
            new(ClaimTypes.Name, user.Username),
            new(ClaimTypes.Role, user.Role)
        };

        var identity = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
        await HttpContext.SignInAsync(CookieAuthenticationDefaults.AuthenticationScheme,
                                      new ClaimsPrincipal(identity));

        return LocalRedirect(returnUrl ?? "/");
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Logout()
    {
        await HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
        return RedirectToAction(nameof(Login));
    }

    [HttpGet]
    public IActionResult Denied() => View();

    /// <summary>
    /// Sign in with JSON instead of a form, for manual testing from a .http file
    /// or curl. The browser login above needs an anti-forgery token, which a REST
    /// client cannot produce -- so this exists as a way around that, and only that.
    ///
    /// Returns 404 outside Development, so it does not exist in a deployed app.
    /// </summary>
    [HttpPost("/api/dev-login")]
    public async Task<IActionResult> DevLogin(
        [FromBody] DevLoginRequest request,
        [FromServices] IWebHostEnvironment environment)
    {
        if (!environment.IsDevelopment())
            return NotFound();

        var user = await _users.AuthenticateAsync(request.Username, request.Password);

        if (user is null)
            return Unauthorized(new { error = "Wrong username or password." });

        var claims = new List<Claim>
        {
            new(ClaimTypes.Name, user.Username),
            new(ClaimTypes.Role, user.Role)
        };

        await HttpContext.SignInAsync(
            CookieAuthenticationDefaults.AuthenticationScheme,
            new ClaimsPrincipal(new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme)));

        // The response carries a Set-Cookie header. Your REST client stores it and
        // sends it on every later request, exactly like a browser would.
        return Ok(new { user.Username, user.Role });
    }
}

/// <summary>Body of POST /api/dev-login.</summary>
public class DevLoginRequest
{
    public string Username { get; set; } = "";
    public string Password { get; set; } = "";
}
