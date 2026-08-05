/* ============================================================================
   02_seed.sql — hardcoded, deterministic data.
   No RAND(), no GETDATE(): the dashboard looks identical on every fresh start.
   One shift (06:00-13:00) on 2026-08-04 across four SMT-area lines.
   ============================================================================ */

USE ShadowDb;
GO

DELETE FROM dbo.Alerts;
DELETE FROM dbo.EhsEvents;
DELETE FROM dbo.ScrapEvents;
DELETE FROM dbo.Readings;
DELETE FROM dbo.WasteStreams;
DELETE FROM dbo.Lines;
DELETE FROM dbo.Users;
GO

/* Ids are written out explicitly: the rows below reference them by number,
   so they must be stable no matter how many times this file is re-run. */

SET IDENTITY_INSERT dbo.Lines ON;
INSERT INTO dbo.Lines (LineId, Code, Name, TargetUnitsPerHour, MaxScrapPercent, MaxEnergyKwhPerUnit, IsActive) VALUES
    (1, 'SMT-A',  'SMT Line A',          120, 3.00, 0.2500, 1),
    (2, 'SMT-B',  'SMT Line B',          120, 3.00, 0.2500, 1),
    (3, 'WAVE-1', 'Wave Solder 1',        90, 4.00, 0.4000, 1),
    (4, 'COAT-1', 'Conformal Coating 1',  60, 5.00, 0.3500, 1);
SET IDENTITY_INSERT dbo.Lines OFF;
GO

SET IDENTITY_INSERT dbo.WasteStreams ON;
INSERT INTO dbo.WasteStreams (WasteStreamId, Name, WasteClass, Uom, DispositionMethod, IsoReference) VALUES
    (1, 'Solder Dross',           'Hazardous',    'kg',  'Licensed hazardous waste contractor', 'ISO 14001 8.1'),
    (2, 'Flux / Solvent Residue', 'Hazardous',    'L',   'Licensed hazardous waste contractor', 'ISO 14001 8.1'),
    (3, 'Scrap PCB Assemblies',   'NonHazardous', 'pcs', 'Certified e-waste recycler',          'ISO 14001 8.1'),
    (4, 'Cardboard / Packaging',  'Recyclable',   'kg',  'On-site recycling compactor',         'ISO 14001 8.2');
SET IDENTITY_INSERT dbo.WasteStreams OFF;
GO

/* --- Hourly readings: 4 lines x 8 hours ---------------------------------- */
INSERT INTO dbo.Readings (LineId, ReadingHour, UnitsProduced, EnergyKwh, WaterM3, EmissionsKg) VALUES
    -- SMT-A: 960 units, 199 kWh -> 0.2073 kWh/unit (under its 0.2500 limit)
    (1, '2026-08-04T06:00:00', 118, 24.00, 0.40, 0.90),
    (1, '2026-08-04T07:00:00', 121, 25.00, 0.40, 0.90),
    (1, '2026-08-04T08:00:00', 119, 24.00, 0.40, 0.90),
    (1, '2026-08-04T09:00:00', 122, 26.00, 0.40, 0.90),
    (1, '2026-08-04T10:00:00', 120, 25.00, 0.40, 0.90),
    (1, '2026-08-04T11:00:00', 117, 24.00, 0.40, 0.90),
    (1, '2026-08-04T12:00:00', 123, 26.00, 0.40, 0.90),
    (1, '2026-08-04T13:00:00', 120, 25.00, 0.40, 0.90),
    -- SMT-B: 937 units, 215 kWh -> 0.2295 kWh/unit
    (2, '2026-08-04T06:00:00', 115, 26.00, 0.40, 0.95),
    (2, '2026-08-04T07:00:00', 118, 27.00, 0.40, 0.95),
    (2, '2026-08-04T08:00:00', 116, 26.00, 0.40, 0.95),
    (2, '2026-08-04T09:00:00', 119, 28.00, 0.40, 0.95),
    (2, '2026-08-04T10:00:00', 117, 27.00, 0.40, 0.95),
    (2, '2026-08-04T11:00:00', 114, 26.00, 0.40, 0.95),
    (2, '2026-08-04T12:00:00', 120, 28.00, 0.40, 0.95),
    (2, '2026-08-04T13:00:00', 118, 27.00, 0.40, 0.95),
    -- WAVE-1: 713 units, 279 kWh -> 0.3913 kWh/unit (under 0.4000, but scrap breaches)
    (3, '2026-08-04T06:00:00',  88, 34.00, 1.20, 2.40),
    (3, '2026-08-04T07:00:00',  90, 35.00, 1.20, 2.40),
    (3, '2026-08-04T08:00:00',  87, 34.00, 1.20, 2.40),
    (3, '2026-08-04T09:00:00',  91, 36.00, 1.20, 2.40),
    (3, '2026-08-04T10:00:00',  89, 35.00, 1.20, 2.40),
    (3, '2026-08-04T11:00:00',  86, 34.00, 1.20, 2.40),
    (3, '2026-08-04T12:00:00',  92, 36.00, 1.20, 2.40),
    (3, '2026-08-04T13:00:00',  90, 35.00, 1.20, 2.40),
    -- COAT-1: 473 units, 199 kWh -> 0.4207 kWh/unit (BREACHES its 0.3500 limit)
    (4, '2026-08-04T06:00:00',  58, 24.00, 0.80, 3.10),
    (4, '2026-08-04T07:00:00',  60, 25.00, 0.80, 3.10),
    (4, '2026-08-04T08:00:00',  57, 24.00, 0.80, 3.10),
    (4, '2026-08-04T09:00:00',  61, 26.00, 0.80, 3.10),
    (4, '2026-08-04T10:00:00',  59, 25.00, 0.80, 3.10),
    (4, '2026-08-04T11:00:00',  56, 24.00, 0.80, 3.10),
    (4, '2026-08-04T12:00:00',  62, 26.00, 0.80, 3.10),
    (4, '2026-08-04T13:00:00',  60, 25.00, 0.80, 3.10);
GO

/* --- Scrap events --------------------------------------------------------
   SMT-A   18 /  960 = 1.88%  (limit 3.00) ok
   SMT-B   24 /  937 = 2.56%  (limit 3.00) ok
   WAVE-1  34 /  713 = 4.77%  (limit 4.00) BREACH
   COAT-1  16 /  473 = 3.38%  (limit 5.00) ok                                */
INSERT INTO dbo.ScrapEvents (LineId, WasteStreamId, OccurredAt, Quantity, ReasonCode, LoggedBy) VALUES
    (1, 3, '2026-08-04T06:45:00',  6, 'TOMBSTONE',     'operator'),
    (1, 3, '2026-08-04T09:15:00',  5, 'MISALIGN',      'operator'),
    (1, 3, '2026-08-04T12:30:00',  7, 'SOLDER-BRIDGE', 'operator'),
    (2, 3, '2026-08-04T07:20:00',  9, 'MISALIGN',      'operator'),
    (2, 3, '2026-08-04T10:05:00',  7, 'TOMBSTONE',     'operator'),
    (2, 3, '2026-08-04T12:50:00',  8, 'SOLDER-BRIDGE', 'operator'),
    (3, 1, '2026-08-04T06:55:00', 12, 'SOLDER-BRIDGE', 'supervisor'),
    (3, 1, '2026-08-04T08:40:00',  8, 'COLD-JOINT',    'supervisor'),
    (3, 1, '2026-08-04T11:10:00',  9, 'DEWET',         'operator'),
    (3, 3, '2026-08-04T13:20:00',  5, 'COLD-JOINT',    'operator'),
    (4, 2, '2026-08-04T07:35:00',  6, 'COATING-VOID',  'operator'),
    (4, 2, '2026-08-04T10:45:00',  4, 'COATING-VOID',  'operator'),
    (4, 3, '2026-08-04T12:15:00',  6, 'DEWET',         'operator');
GO

/* --- EHS events ---------------------------------------------------------- */
INSERT INTO dbo.EhsEvents (LineId, OccurredAt, EventType, Severity, Description) VALUES
    (3, '2026-08-04T08:10:00', 'Spill',         'Medium', 'Flux residue spill at wave solder reservoir; contained with absorbent pads.'),
    (4, '2026-08-04T09:30:00', 'NearMiss',      'Low',    'Operator reported missing chemical splash goggles at the coating station.'),
    (1, '2026-08-04T11:00:00', 'WasteDisposal', 'Low',    'Scrap PCB assemblies transferred to certified e-waste recycler, manifest MX-2026-0814.'),
    (3, '2026-08-04T13:45:00', 'WasteDisposal', 'Medium', 'Solder dross collected for licensed hazardous waste contractor, manifest MX-2026-0815.');
GO

/* --- Users --------------------------------------------------------------- */
INSERT INTO dbo.Users (Username, Password, Role) VALUES
    ('operator',   'operator123', 'Operator'),
    ('supervisor', 'super123',    'Supervisor'),
    ('ehs',        'ehs123',      'EhsCoordinator');
GO

PRINT 'Seed loaded.';
