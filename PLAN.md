# Production Monitoring Dashboard — PLAN

Practice project for the **Kimball Electronics — Software Developer II** posting.
Goal: the smallest codebase that still honestly demonstrates every technical bullet in the post.

This file is the *design rationale* — why the project looks the way it does.
For how to run it and how to change it, read `README.md`.
For the Scrum artefact, read `BACKLOG.md`.

**Status: built.** Sprints 0–4 are delivered; see `BACKLOG.md` for what a next sprint pulls from.

---

## 1. Reading the post carefully

The posting is not a generic web-dev ad. Three things in it shaped the design:

1. **The mission line** — *"control or monitor the manufacturing process, **automate manual
   tasks** and **improve user productivity**"*. Monitoring alone would only answer a third of it,
   so the app also has a background job that raises alerts unattended (`AlertScannerService`)
   and a one-click CSV shift report that replaces rebuilding it in Excel.
2. **The EHS bullet is the longest and most specific one** — hazardous waste, chemicals handling,
   non-hazardous disposition, air emissions, residual water, energy consumption, ISO 14001 *and*
   ISO 45001. That is not flavour text; it says this role touches environmental compliance.
   So EHS is a first-class module (`WasteStreams`, `EhsEvents`, its own screen and its own role),
   not a spare column.
3. **"Familiarity with data analytics and Azure tools" is a plain requirement**; only Python/AI is
   marked *"a plus"*. So the analytics (yield %, scrap %, kWh/unit) are computed in SQL and shown
   in the UI, and the app stays Azure-deployable with no code change. Python stays a stretch.

## 2. What the app does

Four SMT-area lines, one shift of hardcoded data.

- **Dashboard** — per line: target vs. actual, scrap, yield %, energy, water, emissions, alert count.
- **Line detail** — last 8 hourly readings and scrap grouped by reason, with waste routing.
- **Log scrap** — the only write. Validated inside the stored procedure.
- **Environment & Safety** — ISO 14001 waste register and ISO 45001 event log. Role-restricted.
- **Alerts** — raised automatically every 30s by comparing each line against its own thresholds.
- **CSV export** — the shift report.

## 3. Post requirement → where it lives

| Post bullet | Where |
|---|---|
| Proficient in C# .NET | all of `src/Pmd.Web` |
| Strong in OOP and MVC | interfaces + DI in `Services/`; `HomeController`, `AccountController`, `Views/` |
| HTML, JavaScript, web frameworks | `wwwroot/app`, Razor views |
| AngularJS | AngularJS 1.8.3, module + 3 controllers + 1 service + 1 filter |
| Bootstrap | Bootstrap 5.3 — grid, cards, table, modal, badges |
| jQuery | jQuery 3.7 — breach row flash + live table filter |
| Relational Databases and SQL | 7 tables in `db/01_schema.sql` |
| SQL Server procedures **and** functions | 5 procedures, 2 scalar functions, 1 TVF |
| Data analytics | yield %, scrap %, kWh/unit — computed in SQL, surfaced in the UI |
| Automate manual tasks / productivity | `AlertScannerService`, CSV export |
| EHS, ISO 14001 / 45001 | `WasteStreams`, `EhsEvents`, EHS screen, `EhsCoordinator` role |
| Azure tools | config-driven connection string; no SQL Agent dependency |
| Agile / Scrum | `BACKLOG.md` |
| Python / AI *(a plus)* | deliberately out — see §8 |

## 4. Stack decisions and why

- **One ASP.NET Core project**, MVC and Web API side by side. No separate frontend repo, no CORS,
  one deployable. This is what a manufacturing line-of-business app actually looks like.
- **EF Core is present but the SQL is not hidden.** Reads run `EXEC` / TVF calls through
  `FromSqlInterpolated`; writes call `usp_LogScrap`. EF materializes rows and manages the
  connection — it is not used as a query builder. The post asks for procedures and functions;
  generating LINQ would have dodged the exercise.
- **No EF migrations.** The schema is plain `.sql` a DBA can review, which is the norm in shops
  where the database is a shared asset.
- **Libraries vendored, not npm.** Bootstrap, jQuery and AngularJS are files in `wwwroot/lib/`.
  No build step: edit a `.js`, refresh.
- **Cookie auth with three roles** (Operator / Supervisor / EhsCoordinator). RBAC is enforced by
  `[Authorize(Roles = …)]`, never by an `if` in the code.
- **Thresholds live on `Lines`.** Three numbers do not justify a table.
- **The alert scan is an in-process `BackgroundService`, not a SQL Server Agent job** — Agent
  does not exist on Azure SQL Database, so this keeps the app portable.

> ⚠️ **CV wording**: the CV bullet says *"an **Angular** frontend"*. This is **AngularJS 1.x**,
> a different framework. Fix the bullet — the post asks for AngularJS specifically, so the
> correction also makes the match stronger.

## 5. Database

Seven tables, each 4–8 columns:

```
Lines ──┬── Readings          hourly: units, kWh, water m³, emissions kg
        ├── ScrapEvents ───── WasteStreams   hazard class + legal disposition route
        ├── EhsEvents         near-miss / spill / injury / waste disposal
        └── Alerts            written only by usp_ScanThresholds
Users
```

Seed data is hardcoded and deterministic — explicit ids via `SET IDENTITY_INSERT`, fixed
timestamps, no `RAND()`, no `GETDATE()` — so the dashboard is identical on every fresh start.
It is tuned so exactly two lines breach a limit: WAVE-1 on scrap (4.77% vs 4.00%) and COAT-1
on energy (0.4207 vs 0.3500 kWh/unit).

| Object | Type | Purpose |
|---|---|---|
| `fn_YieldPercent` | scalar function | yield %, divide-by-zero guarded. Used by 3 callers. |
| `fn_EnergyPerUnit` | scalar function | kWh per unit — the ISO 14001 intensity metric. |
| `fn_LineReadings` | table-valued function | last N readings; used like a table in `FROM`. |
| `usp_GetLineStatus` | procedure | the dashboard rollup; calls both scalar functions. |
| `usp_GetScrapBreakdown` | procedure | scrap by reason with waste routing. |
| `usp_LogScrap` | procedure | the only write; validates and `THROW`s. |
| `usp_GetWasteSummary` | procedure | the ISO 14001 register. |
| `usp_ScanThresholds` | procedure | rebuilds `dbo.Alerts`; idempotent. |

## 6. The rules that keep it small

1. **Controllers contain no logic** — call a service, return the result.
2. **Only `Services/` touches the database.**
3. **Only `api.service.js` knows a backend URL.**

Those three are why the README's "add a feature" recipe is four steps long.

## 7. Build order used

Vertical slices, each ending in something observable: SQL verified in `sqlcmd` → API verified in
`curl` → UI. Bugs then surface at the layer that caused them. See `BACKLOG.md` sprints 0–4.

## 8. Deliberately out of scope

Unit tests, EF migrations, npm/webpack, HTTPS, hashed passwords, pagination, SignalR, CI.

Optional stretches, in order of value to the application:

- `tools/analytics.py` — pandas over `Readings`, printing an SPC control chart. Covers the
  *"Python / data science workflows is a plus"* bullet in ~40 lines, and matches the SPC
  dashboards already on the CV from ZF TRW.
- Deploy to Azure App Service + Azure SQL. No code change required; it is a talking point either way.

## 9. Definition of done — met

- `docker compose up -d`, apply `db/*.sql`, `dotnet run` → dashboard at `http://localhost:5000`.
- Logging scrap changes yield and can raise a new alert within one refresh.
- `operator` gets 403 from `/api/ehs/*`; `supervisor` and `ehs` get 200.
- A new developer can follow `README.md` and add a column end to end without asking a question.
