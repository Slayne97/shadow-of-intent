/* ============================================================================
   01_schema.sql — database, login and tables.
   Safe to re-run: everything is dropped and recreated.
   ============================================================================ */

IF DB_ID('ShadowDb') IS NULL
    CREATE DATABASE ShadowDb;
GO

USE ShadowDb;
GO

/* --- Application login -------------------------------------------------- */
IF SUSER_ID('shadow') IS NULL
    CREATE LOGIN shadow WITH PASSWORD = 'Shadow!Pass123', CHECK_POLICY = OFF;
GO
IF USER_ID('shadow') IS NULL
    CREATE USER shadow FOR LOGIN shadow;
GO
ALTER ROLE db_owner ADD MEMBER shadow;
GO

/* --- Drop in dependency order ------------------------------------------- */
DROP TABLE IF EXISTS dbo.Alerts;
DROP TABLE IF EXISTS dbo.EhsEvents;
DROP TABLE IF EXISTS dbo.ScrapEvents;
DROP TABLE IF EXISTS dbo.Readings;
DROP TABLE IF EXISTS dbo.WasteStreams;
DROP TABLE IF EXISTS dbo.Lines;
DROP TABLE IF EXISTS dbo.Users;
GO

/* --- Production lines ---------------------------------------------------
   Thresholds live on the line itself, so the alert scan needs no extra table. */
CREATE TABLE dbo.Lines (
    LineId               INT            NOT NULL IDENTITY(1,1) PRIMARY KEY,
    Code                 NVARCHAR(20)   NOT NULL UNIQUE,
    Name                 NVARCHAR(80)   NOT NULL,
    TargetUnitsPerHour   INT            NOT NULL,
    MaxScrapPercent      DECIMAL(5,2)   NOT NULL,   -- quality threshold
    MaxEnergyKwhPerUnit  DECIMAL(10,4)  NOT NULL,   -- ISO 14001 energy threshold
    IsActive             BIT            NOT NULL DEFAULT 1
);
GO

/* --- Hourly meter readings ----------------------------------------------
   One row = one line, one hour. Carries production AND environmental meters,
   because on a real shop floor they come off the same PLC/SCADA poll. */
CREATE TABLE dbo.Readings (
    ReadingId      INT            NOT NULL IDENTITY(1,1) PRIMARY KEY,
    LineId         INT            NOT NULL REFERENCES dbo.Lines(LineId),
    ReadingHour    DATETIME2(0)   NOT NULL,
    UnitsProduced  INT            NOT NULL,
    EnergyKwh      DECIMAL(10,2)  NOT NULL,   -- energy consumption
    WaterM3        DECIMAL(10,2)  NOT NULL,   -- residual water
    EmissionsKg    DECIMAL(10,2)  NOT NULL    -- air emissions (VOC)
);
GO

/* --- Waste stream catalogue (ISO 14001) ---------------------------------
   Every scrap event has to point at a stream, which fixes its hazard class
   and its legal disposition route. */
CREATE TABLE dbo.WasteStreams (
    WasteStreamId      INT            NOT NULL IDENTITY(1,1) PRIMARY KEY,
    Name               NVARCHAR(60)   NOT NULL,
    WasteClass         NVARCHAR(20)   NOT NULL,   -- Hazardous | NonHazardous | Recyclable
    Uom                NVARCHAR(10)   NOT NULL,
    DispositionMethod  NVARCHAR(80)   NOT NULL,
    IsoReference       NVARCHAR(30)   NOT NULL
);
GO

/* --- Scrap events -------------------------------------------------------- */
CREATE TABLE dbo.ScrapEvents (
    ScrapId       INT            NOT NULL IDENTITY(1,1) PRIMARY KEY,
    LineId        INT            NOT NULL REFERENCES dbo.Lines(LineId),
    WasteStreamId INT            NOT NULL REFERENCES dbo.WasteStreams(WasteStreamId),
    OccurredAt    DATETIME2(0)   NOT NULL,
    Quantity      INT            NOT NULL,
    ReasonCode    NVARCHAR(30)   NOT NULL,
    LoggedBy      NVARCHAR(50)   NOT NULL
);
GO

/* --- EHS events (ISO 45001 safety + ISO 14001 disposition) --------------- */
CREATE TABLE dbo.EhsEvents (
    EhsEventId  INT            NOT NULL IDENTITY(1,1) PRIMARY KEY,
    LineId      INT            NOT NULL REFERENCES dbo.Lines(LineId),
    OccurredAt  DATETIME2(0)   NOT NULL,
    EventType   NVARCHAR(20)   NOT NULL,   -- NearMiss | Spill | Injury | WasteDisposal
    Severity    NVARCHAR(10)   NOT NULL,   -- Low | Medium | High
    Description NVARCHAR(300)  NOT NULL
);
GO

/* --- Alerts -------------------------------------------------------------
   Nobody inserts here by hand. The background scanner rewrites this table
   on a timer — this is the "automate manual tasks" part of the app. */
CREATE TABLE dbo.Alerts (
    AlertId     INT            NOT NULL IDENTITY(1,1) PRIMARY KEY,
    LineId      INT            NOT NULL REFERENCES dbo.Lines(LineId),
    Metric      NVARCHAR(30)   NOT NULL,
    Value       DECIMAL(10,4)  NOT NULL,
    Threshold   DECIMAL(10,4)  NOT NULL,
    Message     NVARCHAR(200)  NOT NULL,
    RaisedAtUtc DATETIME2(0)   NOT NULL
);
GO

/* --- Users --------------------------------------------------------------
   !! LAB ONLY !! Passwords are stored in plain text so the seed stays
   readable. A real app hashes with ASP.NET Core Identity / PBKDF2. */
CREATE TABLE dbo.Users (
    UserId   INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    Username NVARCHAR(50)  NOT NULL UNIQUE,
    Password NVARCHAR(50)  NOT NULL,
    Role     NVARCHAR(20)  NOT NULL   -- Operator | Supervisor | EhsCoordinator
);
GO

PRINT 'Schema created.';
