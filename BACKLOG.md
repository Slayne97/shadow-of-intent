# Backlog

The Scrum artefact for this project. Written after the fact for the sprints already
delivered, so the format is honest about what "done" meant.

**Roles:** Operator (runs a line) · Supervisor (runs the shift) · EHS Coordinator (owns compliance).

---

## Definition of Done

- The feature works end to end from the browser against a fresh `docker compose up`.
- SQL changes are in `db/*.sql` and survive a re-run of all three files.
- README updated if a new concept or layer appeared.
- No logic added to a controller.

---

## Sprint 0 — Infrastructure ✅

| # | Story | Acceptance criteria |
|---|---|---|
| 0.1 | As a developer, I want the database in Docker so any machine can run it. | `docker compose up -d` gives a healthy SQL Server; `shadow` login works. |
| 0.2 | As a developer, I want deterministic seed data so screenshots and demos are stable. | Re-running `02_seed.sql` always yields the same 4 lines, 32 readings, 13 scrap events. |
| 0.3 | As a DBA, I want the business rules in procedures and functions, not hidden in the app. | `usp_GetLineStatus` returns yields; `fn_YieldPercent` guards divide-by-zero. |

## Sprint 1 — Backend reads ✅

| # | Story | Acceptance criteria |
|---|---|---|
| 1.1 | As a supervisor, I want current status for every line. | `GET /api/lines` returns one JSON row per active line. |
| 1.2 | As a supervisor, I want the recent hourly trend for a line. | `GET /api/lines/{id}/readings?topN=8` reads through `fn_LineReadings`. |
| 1.3 | As a developer, I want database access isolated behind an interface. | Only `Services/` references `AppDbContext`; controllers take `IProductionService`. |

## Sprint 2 — Frontend ✅

| # | Story | Acceptance criteria |
|---|---|---|
| 2.1 | As a supervisor, I want a dashboard table of all lines. | AngularJS renders `/api/lines`; Bootstrap table; no build step required. |
| 2.2 | As a supervisor, I want breaching lines to stand out. | jQuery flashes rows with `alertCount > 0` red on render. |
| 2.3 | As a supervisor, I want to find a line quickly on a big screen. | jQuery live filter hides non-matching rows as I type. |
| 2.4 | As a supervisor, I want to drill into one line. | `#!/lines/:id` shows hourly readings and scrap grouped by reason. |

## Sprint 3 — Writes, EHS and access control ✅

| # | Story | Acceptance criteria |
|---|---|---|
| 3.1 | As an operator, I want to log a scrap event from the dashboard. | Bootstrap modal posts to `/api/scrap`; yield updates on refresh. |
| 3.2 | As a DBA, I want invalid scrap rejected regardless of caller. | `usp_LogScrap` THROWs on qty ≤ 0, unknown line, unknown stream, blank reason; API returns 400 with that message. |
| 3.3 | As an EHS coordinator, I want the ISO 14001 waste register. | `/api/ehs/waste` totals quantity per stream with class and disposition. |
| 3.4 | As an EHS coordinator, I want ISO 45001 safety events visible. | `/api/ehs/events` lists near-miss / spill / injury / disposal by line. |
| 3.5 | As a plant manager, I want EHS data restricted. | Operator receives 403 from `/api/ehs/*`; Supervisor and EhsCoordinator receive 200. |
| 3.6 | As a supervisor, I want to stop manually watching for limit breaches. | `AlertScannerService` runs `usp_ScanThresholds` every 30s and rewrites `dbo.Alerts`. |
| 3.7 | As a supervisor, I want the shift report without rebuilding it in Excel. | `GET /api/export/production.csv` downloads the current dashboard. |

## Sprint 4 — Documentation ✅

| # | Story | Acceptance criteria |
|---|---|---|
| 4.1 | As a new developer, I want to understand the codebase without asking anyone. | README has a glossary, an architecture diagram and the three layering rules. |
| 4.2 | As a new developer, I want to add a feature by following a recipe. | README contains a worked end-to-end example plus new-screen and new-job recipes. |

---

## Product backlog (not started)

Ordered by value, roughly estimated. This is what a next sprint would pull from.

| # | Story | Size | Notes |
|---|---|---|---|
| 5.1 | As a supervisor, I want downtime reasons tracked per line. | M | New table + proc; follows the "new screen" recipe exactly. |
| 5.2 | As a supervisor, I want the dashboard to refresh itself. | S | `$interval` poll, or SignalR if push is wanted. |
| 5.3 | As an EHS coordinator, I want to file a safety event from the UI. | M | `usp_LogEhsEvent` mirroring `usp_LogScrap`. |
| 5.4 | As a plant manager, I want OEE (availability × performance × quality). | M | Needs 5.1 first; quality is already `fn_YieldPercent`. |
| 5.5 | As a quality engineer, I want an SPC control chart for a line. | L | X-bar/R over `Readings`; the Python analytics stretch. |
| 5.6 | As an admin, I want to edit line thresholds in the UI. | S | Supervisor-only write against `dbo.Lines`. |
| 5.7 | As security, I want hashed passwords and real accounts. | M | Swap `UserService` for ASP.NET Core Identity. |
| 5.8 | As a developer, I want tests around the procedures. | M | The validation rules in `usp_LogScrap` are the highest-value target. |

---

## Retrospective notes

**Went well** — building bottom-up (SQL verified in `sqlcmd`, then API verified in `curl`,
then UI) meant every bug was found at the layer that caused it.

**Bit us** — `DBCC CHECKIDENT(…, RESEED, 0)` on a never-populated table makes the first
identity `0`, not `1`, which broke the foreign keys in the seed. Fixed by writing ids
explicitly with `SET IDENTITY_INSERT`, which is more readable anyway.

**Change next time** — write the acceptance criteria before the SQL. Two procedures were
rewritten because the shape they returned did not match what the screen actually needed.
