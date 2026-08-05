using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.EntityFrameworkCore;
using Pmd.Web.Data;
using Pmd.Web.Services;

// This file is the map of the application. Read it top to bottom and you know
// what exists (services) and what happens to each request (middleware).

var builder = WebApplication.CreateBuilder(args);

// ---------------------------------------------------------------------------
// 1. Register services. This is the dependency injection container.
//    Ask for IProductionService in a constructor and you get a ProductionService.
// ---------------------------------------------------------------------------
builder.Services.AddControllersWithViews();   // MVC (views) + Web API (JSON)

builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("Default")));

// Scoped = one instance per HTTP request. The right default for anything
// that touches the database.
builder.Services.AddScoped<IProductionService, ProductionService>();
builder.Services.AddScoped<IEhsService, EhsService>();
builder.Services.AddScoped<IUserService, UserService>();

// Singleton that runs for the lifetime of the process, on its own timer.
builder.Services.AddHostedService<AlertScannerService>();

builder.Services
    .AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/Account/Login";
        options.AccessDeniedPath = "/Account/Denied";
        options.ExpireTimeSpan = TimeSpan.FromHours(8);   // one shift
    });

builder.Services.AddAuthorization();

var app = builder.Build();

// ---------------------------------------------------------------------------
// 2. The middleware pipeline. Every request passes through these in order.
//    Authentication ("who are you?") must come before Authorization ("may you?").
// ---------------------------------------------------------------------------
app.UseStaticFiles();       // serves wwwroot/** as-is: this is how AngularJS is delivered
app.UseRouting();
app.UseAuthentication();
app.UseAuthorization();

// MVC: /Controller/Action -- renders Views/Controller/Action.cshtml
app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

// Web API: whatever each controller's [Route(...)] attribute says
app.MapControllers();

app.Run();
