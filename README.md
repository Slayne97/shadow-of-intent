# Production Monitoring Dashboard

A deliberately small shop-floor monitoring app: **C# / ASP.NET Core MVC + Web API**,
**AngularJS 1.8**, **Bootstrap 5**, **jQuery 3**, **SQL Server** with stored procedures
and functions, in Docker.

It monitors four SMT-area production lines — output, scrap, yield — alongside their
environmental meters (energy, water, air emissions) and an ISO 14001 / ISO 45001
waste-and-safety register. A background job scans thresholds and raises alerts
without anyone asking it to.

About 1,800 hand-written lines including comments: ~480 SQL, ~680 C#, ~630 Razor/JS/HTML.
It is meant to be read.

---

## Run it

```bash
make dev        # database up + schema loaded + app running at http://localhost:5000
```

Run `make` on its own to list every target. The ones you'll actually use:

| Target | Does |
|---|---|
| `make dev` | The whole thing, from nothing. Start here. |
| `make run` | Just run the app (database already up). |
| `make watch` | Same, with hot reload on C# changes. |
| `make reseed` | Put the data back to its documented state after logging scrap. |
| `make sql` | Interactive `sqlcmd` shell on `ShadowDb`. |
| `make status` | Is the container healthy, is the app answering. |
| `make clean` | Stop everything and delete the volume and build output. |

<details>
<summary>Without <code>make</code></summary>

```bash
docker compose up -d                       # SQL Server 2022

for f in db/*.sql; do                      # schema, seed, procedures
  docker exec -i pmd-sql /opt/mssql-tools18/bin/sqlcmd \
    -S localhost -U sa -P 'Shadow!Pass123' -C -b -i /dev/stdin < "$f"
done

dotnet run --project src/Pmd.Web           # http://localhost:5000
```
</details>

> The `.sql` files are piped over **stdin** rather than bind-mounted, because a mounted
> directory can serve the container a stale copy of a file with no error.

Sign in with any of the seeded accounts:

| Username | Password | Role | Can see |
|---|---|---|---|
| `operator` | `operator123` | Operator | dashboard, line detail, log scrap |
| `supervisor` | `super123` | Supervisor | + Environment & Safety |
| `ehs` | `ehs123` | EhsCoordinator | + Environment & Safety |

Passwords are plain text on purpose so the seed file stays readable. Do not copy that part.

---

## Glossary

### Domain

| Term | Meaning |
|---|---|
| **Line** | A production line. Carries a target rate and its own scrap/energy limits. |
| **Reading** | One line, one hour: units produced plus energy, water and emissions meters. |
| **Scrap event** | Units rejected, with a reason code and a waste stream. The only thing users write. |
| **Yield %** | `(produced − scrapped) / produced × 100`. The headline quality number. |
| **Scrap %** | `100 − yield`. What the alert scanner compares to the line's limit. |
| **Energy intensity** | kWh per unit produced. The ISO 14001 metric — total kWh alone says nothing. |
| **Waste stream** | A category of waste with a fixed hazard class and legal disposal route. |
| **Waste class** | `Hazardous` / `NonHazardous` / `Recyclable`. Decides how it must leave the site. |
| **Disposition method** | Where the waste legally goes (licensed contractor, e-waste recycler, …). |
| **EHS event** | A safety or disposal record: near-miss, spill, injury, waste disposal. |
| **Alert** | A threshold breach. Written *only* by the background scanner, never by hand. |
| **ISO 14001 / 45001** | Environmental / occupational-health-and-safety management standards. |

### .NET and web

| Term | Meaning | Closest thing you know |
|---|---|---|
| **Solution** (`.sln`, or `.slnx` since .NET 9) | A list of projects that build together | a workspace |
| **Project** (`.csproj`) | One compiled unit + its dependencies | `pyproject.toml`, `go.mod` |
| **MVC** | Model–View–Controller | Django's MTV |
| **Controller** | Class that handles requests | Django `views.py`, a Go handler |
| **Action** | One method on a controller | one view function |
| **View** (`.cshtml`) | Server-rendered HTML template | a Django template |
| **Razor** | The `@`-syntax templating engine | Jinja / `html/template` |
| **`_Layout.cshtml`** | The base template others wrap in | `base.html` |
| **`wwwroot`** | Folder served as static files at `/` | Django `static/` |
| **Web API** | Controllers returning JSON instead of HTML | DRF |
| **`Controller` vs `ControllerBase`** | with view support / without | — |
| **DTO** | A plain class describing a payload shape | a serializer's output |
| **DI container** | Builds objects and their dependencies | manual wiring, `wire` |
| **Scoped / Singleton** | One per request / one per process | — |
| **`IFoo`** | Interface. C# convention prefixes them with `I`. | a Go interface |
| **EF Core** | The ORM | Django ORM, SQLAlchemy |
| **`DbContext`** | Database session | a Django connection + manager |
| **Keyless entity** | A result shape with no primary key | a `sqlc` row struct |
| **`FromSqlInterpolated`** | Runs SQL with real parameters | `cursor.execute(sql, params)` |
| **`Task<T>` / `async` / `await`** | Async return type and keywords | identical to Python's |
| **Claim** | A fact about the signed-in user | a JWT/session field |
| **`[Authorize]`** | Attribute enforcing auth on a class or method | `@login_required` |
| **Middleware** | Pipeline stage every request passes through | Django middleware |
| **`BackgroundService`** | Long-running task inside the web process | Celery beat, a goroutine |

### AngularJS

| Term | Meaning |
|---|---|
| **Module** | The app namespace. Everything registers on `angular.module('pmd')`. |
| **Controller** | Supplies data to one template. Here exposed as `vm` (`controllerAs`). |
| **Service / factory** | Reusable, injectable singleton. `api` is our only one. |
| **`$http`** | The AJAX client. Returns promises. |
| **`ngRoute` / `$routeProvider`** | Client-side routing on `#!/…` URLs. No server round trip. |
| **`ng-repeat` / `ng-if` / `ng-model`** | Loop / conditional / two-way input binding. |
| **`{{ expression }}`** | Interpolation, re-rendered when data changes. |
| **Filter** | A formatter used with `\|`, e.g. `{{ x \| number:2 }}`. |
| **Digest cycle** | Angular's change detection. `$http` triggers it; raw jQuery does not. |

---

## Architecture

### One app, not two

There is no separate frontend project, no npm, no bundler, no CORS. One ASP.NET Core
process serves the HTML shell, the JSON API **and** the JavaScript files. Bootstrap,
jQuery and AngularJS are checked into `wwwroot/lib/` as plain files.

Editing a `.js` and refreshing the browser is the entire front-end loop.

### The one diagram that matters

```
  Browser
    │
    │  #!/dashboard                            ← AngularJS routing, no server hit
    ▼
  dashboard.controller.js
    │  vm.lines
    ▼
  api.service.js ──── GET /api/lines ─────►  LinesController        (Controllers/Api/)
                                                  │  thin: no logic
                                                  ▼
                                             IProductionService     (Services/)
                                                  │  the only layer that knows SQL exists
                                                  ▼
                                             AppDbContext           (Data/)
                                                  │
                                                  ▼
                                             EXEC usp_GetLineStatus (db/03_*.sql)
                                                  └─► fn_YieldPercent, fn_EnergyPerUnit
```

And once every 30 seconds, with nobody involved:

```
  AlertScannerService ──► IProductionService ──► EXEC usp_ScanThresholds ──► dbo.Alerts
```

### Every panel names its SQL

Each screen labels the database object that fills it:

```
Shift status   via usp_GetLineStatus
Yield %        via fn_YieldPercent
Hourly readings via fn_LineReadings
```

So you can go from a number on screen to the SQL that produced it without grepping.
It is a teaching aid, not a product feature — the markup is
`<span class="sql-src">usp_Whatever</span>` and the `.sql-src` rule in `wwwroot/css/site.css`.
Delete both and the app is unchanged.

**Keep it honest when you add a feature:** if a panel is fed by a plain `SELECT`
rather than a procedure, say so (the ISO 45001 event table does). A label that
claims a procedure that does not exist is worse than no label.

### Three rules that keep it small

1. **Controllers contain no logic.** They call a service and return the result. If a
   controller method is longer than three lines, something belongs in a service.
2. **Only `Services/` touches the database.** Nothing else takes an `AppDbContext`.
3. **Only `api.service.js` knows a URL.** Angular controllers ask `api` for data.

Follow those and the "add a feature" recipe below stays four steps long.

### Where the logic lives, and why

Business rules sit in **SQL**, not C#:

- `usp_LogScrap` validates and rejects with `THROW`, so a second caller cannot skip it.
- `fn_YieldPercent` defines yield once; three call sites share the definition.
- `usp_ScanThresholds` decides what an alert is.

C# then does what C# is good at: HTTP, auth, DI, and turning rows into JSON. This is
what a shop with a real DBA looks like, and it is what the job posting asks for.

### Directory tree

```
shadow-of-intent/
├─ Makefile                   every command you need; `make` lists them
├─ requests.http              manual API tests; send the login block first
├─ docker-compose.yml         SQL Server only; the app runs on the host
├─ db/
│  ├─ 01_schema.sql           7 tables, login, drops-and-recreates
│  ├─ 02_seed.sql             hardcoded deterministic data — no RAND(), no GETDATE()
│  └─ 03_programmability.sql  2 functions + 1 TVF + 5 procedures
└─ src/Pmd.Web/
   ├─ Program.cs              the map: DI registrations, then the middleware pipeline
   ├─ appsettings.json        connection string
   ├─ Data/AppDbContext.cs    EF Core session; result shapes only, no mapped tables
   ├─ Models/                 DTOs — property names must match SQL column names
   ├─ Services/               ALL database access
   │  ├─ ProductionService.cs     lines, readings, scrap, alerts
   │  ├─ EhsService.cs            waste register, safety events
   │  ├─ UserService.cs           login lookup
   │  └─ AlertScannerService.cs   the 30-second background job
   ├─ Controllers/
   │  ├─ HomeController.cs        MVC — renders the SPA shell
   │  ├─ AccountController.cs     MVC — login/logout form
   │  └─ Api/                     Web API — JSON only
   ├─ Views/                   Razor: _Layout, Home/Index (shell), Account/Login
   └─ wwwroot/
      ├─ lib/                  bootstrap, jquery, angularjs — vendored, not npm
      └─ app/                  the AngularJS app
         ├─ app.js                 module + routes + a filter
         ├─ api.service.js         the only place backend URLs appear
         ├─ *.controller.js        one per screen
         └─ views/*.html           one template per screen
```

### Data model

```
Lines ──┬── Readings          hourly meters: units, kWh, water, emissions
        ├── ScrapEvents ───── WasteStreams   class + legal disposition route
        ├── EhsEvents         near-miss, spill, injury, disposal
        └── Alerts            written only by usp_ScanThresholds

Users                         login + role (standalone)
```

Thresholds (`MaxScrapPercent`, `MaxEnergyKwhPerUnit`) live on `Lines` — that avoids a
whole extra table for three numbers.

### Where each job requirement lives

| Requirement | Where |
|---|---|
| C# .NET | all of `src/Pmd.Web` |
| MVC | `HomeController`, `AccountController`, `Views/` |
| Web API | `Controllers/Api/` |
| AngularJS | `wwwroot/app/` |
| Bootstrap | every `.cshtml` and `.html` |
| jQuery | `dashboard.controller.js` — row flash + live table filter |
| OOP / dependency inversion | interfaces in `Services/`, injected in `Program.cs` |
| SQL Server procedures **and** functions | `db/03_programmability.sql` |
| Relational design | `db/01_schema.sql` |
| Data analytics | yield %, scrap %, kWh/unit — computed in SQL |
| Automating manual tasks | `AlertScannerService` + CSV export |
| ISO 14001 / 45001, waste, emissions, energy | `WasteStreams`, `EhsEvents`, EHS screen |
| Role-based access | `[Authorize(Roles = "…")]` on `EhsController` |
| Azure-ready | connection string comes from config; no SQL Agent dependency |
| Agile / Scrum | `BACKLOG.md` |

---

## Guide: adding a feature

Almost every change is the **same four steps, in this order**, bottom to top. Do them
one at a time and verify each before moving up — that is how you find the mistake at
the layer that made it.

```
1. SQL        db/03_programmability.sql   → verify with sqlcmd
2. Model      Models/*.cs                 → property names match SQL columns
3. Service    Services/*.cs               → one method
4. Controller Controllers/Api/*.cs        → one endpoint, no logic
5. Angular    api.service.js + controller + view
```

### Worked example: add an **OEE-style availability** column

Say every line should also show `UptimeMinutes` per shift.

**1. SQL** — add the column, seed it, and return it.

```sql
-- db/01_schema.sql, in CREATE TABLE dbo.Readings
UptimeMinutes INT NOT NULL DEFAULT 60,

-- db/03_programmability.sql, inside usp_GetLineStatus's first LEFT JOIN subquery
SUM(UptimeMinutes) AS UptimeMinutes,
-- ...and in the outer SELECT list
ISNULL(p.UptimeMinutes, 0) AS UptimeMinutes,
```

Apply and check it *before writing any C#*:

```bash
docker exec -i pmd-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa \
  -P 'Shadow!Pass123' -C -d ShadowDb -Q "EXEC dbo.usp_GetLineStatus"
```

**2. Model** — add the property to `Models/ProductionModels.cs`. The name must match
the SQL column exactly, or EF silently leaves it at zero:

```csharp
public int UptimeMinutes { get; set; }
```

**3. Service** — nothing to do. `GetLineStatusAsync` already returns whatever the
procedure returns. *This is the payoff of the layering.*

**4. Controller** — also nothing to do. It returns the service's result.

Confirm the API before touching the browser:

```bash
curl -s -b cookies.txt http://localhost:5000/api/lines | grep uptimeMinutes
```

**5. Angular** — one header and one cell in `wwwroot/app/views/dashboard.html`:

```html
<th class="text-end">Uptime min</th>
...
<td class="text-end">{{ line.uptimeMinutes }}</td>
```

Refresh. Done — no build, no restart for the HTML.

> **Gotcha:** C# `UptimeMinutes` arrives in JSON as `uptimeMinutes`. ASP.NET Core
> camel-cases property names by default. Matching the C# casing in the template is
> the single most common mistake here.

### Recipe: add a whole new screen

To add, say, a **Downtime** page:

1. **SQL** — `usp_GetDowntime` in `db/03_programmability.sql`.
2. **Model** — a `Downtime` class in `Models/`.
3. **`AppDbContext`** — a `DbSet<Downtime>` **and** a `.HasNoKey()` line. Forgetting
   the second one gives you a startup error about a missing primary key.
4. **Service** — a method on `IProductionService` and its implementation.
5. **Controller** — `Controllers/Api/DowntimeController.cs`, three lines.
6. **`api.service.js`** — `getDowntime: function () { return get('/api/downtime'); }`.
7. **Controller + template** — `downtime.controller.js`, `views/downtime.html`.
8. **Route** — a `.when('/downtime', {...})` block in `app.js`.
   Add a `<span class="sql-src">usp_GetDowntime</span>` to the panel heading while you are there.
9. **Script tag** — add the new `.js` to the `@section Scripts` in `Views/Home/Index.cshtml`.
   *Easy to forget: the controller silently does not exist and the page renders blank.*

### Recipe: restrict something to a role

```csharp
[Authorize(Roles = "Supervisor,EhsCoordinator")]
```

on the controller class or a single action. Then hide the link in the UI for tidiness —
but the attribute is the actual security boundary. `EhsController` is the worked example;
`ehs.controller.js` shows how the front end handles the resulting 403.

### Recipe: add a background job

Copy `AlertScannerService.cs`, change the interval and the service call, and register it
in `Program.cs` with `builder.Services.AddHostedService<YourService>()`. The one thing
not to get wrong: a hosted service is a **singleton**, so it must create a scope per tick
to borrow a scoped `AppDbContext`, exactly as that file does.

---

## Conventions

Standard C# conventions are used throughout: `PascalCase` for public members,
`I`-prefixed interfaces, `Async` suffix on async methods, namespace mirroring folder path.

Two deviations, both for readability at this size:

- **Interface and implementation share a file** (`IProductionService` and
  `ProductionService` in `ProductionService.cs`). Bigger codebases split them.
- **DTOs are grouped by area** (`ProductionModels.cs`, `EhsModels.cs`) instead of one
  five-line file per class.

---

## What this deliberately does not have

Unit tests, EF migrations, npm/webpack, HTTPS, hashed passwords, pagination, SignalR
push, CI. Each was left out to keep the codebase readable, not because it does not matter —
this is a learning scaffold, not a production system.

**Not included but worth knowing:** deploying this to Azure needs no code change. The
connection string already comes from configuration (set `ConnectionStrings__Default` as
an App Service setting pointing at Azure SQL), and the alert scan runs in-process rather
than as a SQL Server Agent job — Agent does not exist on Azure SQL Database.
