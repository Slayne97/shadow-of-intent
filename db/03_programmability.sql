/* ============================================================================
   03_programmability.sql — functions and stored procedures.
   This file is the point of the project: the C# side calls these, it does not
   build queries of its own.
   ============================================================================ */

USE ShadowDb;
GO

DROP PROCEDURE IF EXISTS dbo.usp_ScanThresholds;
DROP PROCEDURE IF EXISTS dbo.usp_GetWasteSummary;
DROP PROCEDURE IF EXISTS dbo.usp_GetScrapBreakdown;
DROP PROCEDURE IF EXISTS dbo.usp_GetLineStatus;
DROP PROCEDURE IF EXISTS dbo.usp_LogScrap;
DROP FUNCTION  IF EXISTS dbo.fn_LineReadings;
DROP FUNCTION  IF EXISTS dbo.fn_EnergyPerUnit;
DROP FUNCTION  IF EXISTS dbo.fn_YieldPercent;
GO

/* ---------------------------------------------------------------------------
   SCALAR FUNCTION — yield %.
   Guards divide-by-zero. Written once here instead of in every query.
   --------------------------------------------------------------------------- */
CREATE FUNCTION dbo.fn_YieldPercent (@UnitsProduced INT, @ScrapUnits INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    IF @UnitsProduced IS NULL OR @UnitsProduced <= 0
        RETURN 0;
    RETURN CAST((@UnitsProduced - ISNULL(@ScrapUnits, 0)) * 100.0 / @UnitsProduced AS DECIMAL(5,2));
END
GO

/* ---------------------------------------------------------------------------
   SCALAR FUNCTION — energy intensity (kWh per good unit). ISO 14001 metric.
   --------------------------------------------------------------------------- */
CREATE FUNCTION dbo.fn_EnergyPerUnit (@EnergyKwh DECIMAL(10,2), @UnitsProduced INT)
RETURNS DECIMAL(10,4)
AS
BEGIN
    IF @UnitsProduced IS NULL OR @UnitsProduced <= 0
        RETURN 0;
    RETURN CAST(ISNULL(@EnergyKwh, 0) / @UnitsProduced AS DECIMAL(10,4));
END
GO

/* ---------------------------------------------------------------------------
   TABLE-VALUED FUNCTION — the most recent N readings for one line.
   Used like a table: SELECT * FROM dbo.fn_LineReadings(3, 8)
   --------------------------------------------------------------------------- */
CREATE FUNCTION dbo.fn_LineReadings (@LineId INT, @TopN INT)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (@TopN)
           r.ReadingHour,
           r.UnitsProduced,
           r.EnergyKwh,
           r.WaterM3,
           r.EmissionsKg,
           dbo.fn_EnergyPerUnit(r.EnergyKwh, r.UnitsProduced) AS EnergyPerUnit
    FROM   dbo.Readings r
    WHERE  r.LineId = @LineId
    ORDER  BY r.ReadingHour DESC
);
GO

/* ---------------------------------------------------------------------------
   PROCEDURE — the dashboard query. One row per active line.
   Note it calls both scalar functions instead of repeating the arithmetic.
   --------------------------------------------------------------------------- */
CREATE PROCEDURE dbo.usp_GetLineStatus
AS
BEGIN
    SET NOCOUNT ON;

    SELECT l.LineId,
           l.Code,
           l.Name,
           l.TargetUnitsPerHour,
           ISNULL(p.UnitsProduced, 0)                                              AS UnitsProduced,
           ISNULL(s.ScrapUnits, 0)                                                 AS ScrapUnits,
           dbo.fn_YieldPercent(ISNULL(p.UnitsProduced, 0), ISNULL(s.ScrapUnits, 0)) AS YieldPercent,
           ISNULL(p.EnergyKwh, 0)                                                  AS EnergyKwh,
           dbo.fn_EnergyPerUnit(ISNULL(p.EnergyKwh, 0), ISNULL(p.UnitsProduced, 0)) AS EnergyPerUnit,
           ISNULL(p.WaterM3, 0)                                                    AS WaterM3,
           ISNULL(p.EmissionsKg, 0)                                                AS EmissionsKg,
           l.MaxScrapPercent,
           l.MaxEnergyKwhPerUnit,
           ISNULL(a.AlertCount, 0)                                                 AS AlertCount
    FROM   dbo.Lines l
    LEFT JOIN (SELECT LineId,
                      SUM(UnitsProduced) AS UnitsProduced,
                      SUM(EnergyKwh)     AS EnergyKwh,
                      SUM(WaterM3)       AS WaterM3,
                      SUM(EmissionsKg)   AS EmissionsKg
               FROM   dbo.Readings
               GROUP  BY LineId) p ON p.LineId = l.LineId
    LEFT JOIN (SELECT LineId, SUM(Quantity) AS ScrapUnits
               FROM   dbo.ScrapEvents
               GROUP  BY LineId) s ON s.LineId = l.LineId
    LEFT JOIN (SELECT LineId, COUNT(*) AS AlertCount
               FROM   dbo.Alerts
               GROUP  BY LineId) a ON a.LineId = l.LineId
    WHERE  l.IsActive = 1
    ORDER  BY l.Code;
END
GO

/* ---------------------------------------------------------------------------
   PROCEDURE — scrap grouped by reason for one line, with its waste routing.
   --------------------------------------------------------------------------- */
CREATE PROCEDURE dbo.usp_GetScrapBreakdown @LineId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT se.ReasonCode,
           ws.Name              AS WasteStream,
           ws.WasteClass,
           ws.DispositionMethod,
           SUM(se.Quantity)     AS Quantity,
           COUNT(*)             AS EventCount
    FROM   dbo.ScrapEvents se
    JOIN   dbo.WasteStreams ws ON ws.WasteStreamId = se.WasteStreamId
    WHERE  se.LineId = @LineId
    GROUP  BY se.ReasonCode, ws.Name, ws.WasteClass, ws.DispositionMethod
    ORDER  BY SUM(se.Quantity) DESC;
END
GO

/* ---------------------------------------------------------------------------
   PROCEDURE — the only write path in the app.
   Validation lives here, so it cannot be bypassed by a second caller.
   --------------------------------------------------------------------------- */
CREATE PROCEDURE dbo.usp_LogScrap
    @LineId        INT,
    @WasteStreamId INT,
    @Quantity      INT,
    @ReasonCode    NVARCHAR(30),
    @LoggedBy      NVARCHAR(50),
    @OccurredAt    DATETIME2(0)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Lines WHERE LineId = @LineId AND IsActive = 1)
        THROW 50001, 'Unknown or inactive production line.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.WasteStreams WHERE WasteStreamId = @WasteStreamId)
        THROW 50002, 'Unknown waste stream.', 1;

    IF @Quantity IS NULL OR @Quantity <= 0
        THROW 50003, 'Quantity must be greater than zero.', 1;

    IF @ReasonCode IS NULL OR LTRIM(RTRIM(@ReasonCode)) = ''
        THROW 50004, 'Reason code is required.', 1;

    INSERT INTO dbo.ScrapEvents (LineId, WasteStreamId, OccurredAt, Quantity, ReasonCode, LoggedBy)
    VALUES (@LineId, @WasteStreamId, @OccurredAt, @Quantity, UPPER(LTRIM(RTRIM(@ReasonCode))), @LoggedBy);
END
GO

/* ---------------------------------------------------------------------------
   PROCEDURE — ISO 14001 waste register: everything scrapped, by stream.
   --------------------------------------------------------------------------- */
CREATE PROCEDURE dbo.usp_GetWasteSummary
AS
BEGIN
    SET NOCOUNT ON;

    SELECT ws.Name              AS WasteStream,
           ws.WasteClass,
           ws.Uom,
           ws.DispositionMethod,
           ws.IsoReference,
           ISNULL(SUM(se.Quantity), 0) AS Quantity,
           COUNT(se.ScrapId)           AS EventCount
    FROM   dbo.WasteStreams ws
    LEFT JOIN dbo.ScrapEvents se ON se.WasteStreamId = ws.WasteStreamId
    GROUP  BY ws.Name, ws.WasteClass, ws.Uom, ws.DispositionMethod, ws.IsoReference
    ORDER  BY CASE ws.WasteClass WHEN 'Hazardous' THEN 0 WHEN 'NonHazardous' THEN 1 ELSE 2 END,
              ws.Name;
END
GO

/* ---------------------------------------------------------------------------
   PROCEDURE — the automated part. Rewrites dbo.Alerts from current data.
   Called on a timer by AlertScannerService, never by a human.
   Idempotent: it clears and rebuilds, so running it twice changes nothing.
   --------------------------------------------------------------------------- */
CREATE PROCEDURE dbo.usp_ScanThresholds
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.Alerts;

    ;WITH totals AS (
        SELECT l.LineId,
               l.Code,
               l.MaxScrapPercent,
               l.MaxEnergyKwhPerUnit,
               ISNULL(p.UnitsProduced, 0) AS UnitsProduced,
               ISNULL(p.EnergyKwh, 0)     AS EnergyKwh,
               ISNULL(s.ScrapUnits, 0)    AS ScrapUnits
        FROM   dbo.Lines l
        LEFT JOIN (SELECT LineId, SUM(UnitsProduced) AS UnitsProduced, SUM(EnergyKwh) AS EnergyKwh
                   FROM dbo.Readings GROUP BY LineId) p ON p.LineId = l.LineId
        LEFT JOIN (SELECT LineId, SUM(Quantity) AS ScrapUnits
                   FROM dbo.ScrapEvents GROUP BY LineId) s ON s.LineId = l.LineId
        WHERE  l.IsActive = 1
    )
    INSERT INTO dbo.Alerts (LineId, Metric, Value, Threshold, Message, RaisedAtUtc)
    SELECT LineId,
           'ScrapPercent',
           CAST(100.0 - dbo.fn_YieldPercent(UnitsProduced, ScrapUnits) AS DECIMAL(10,4)),
           MaxScrapPercent,
           CONCAT(Code, ': scrap ',
                  FORMAT(100.0 - dbo.fn_YieldPercent(UnitsProduced, ScrapUnits), 'N2'),
                  '% is above the ', FORMAT(MaxScrapPercent, 'N2'), '% limit.'),
           SYSUTCDATETIME()
    FROM   totals
    WHERE  UnitsProduced > 0
      AND  100.0 - dbo.fn_YieldPercent(UnitsProduced, ScrapUnits) > MaxScrapPercent

    UNION ALL

    SELECT LineId,
           'EnergyPerUnit',
           dbo.fn_EnergyPerUnit(EnergyKwh, UnitsProduced),
           MaxEnergyKwhPerUnit,
           CONCAT(Code, ': energy ',
                  FORMAT(dbo.fn_EnergyPerUnit(EnergyKwh, UnitsProduced), 'N4'),
                  ' kWh/unit is above the ', FORMAT(MaxEnergyKwhPerUnit, 'N4'), ' limit.'),
           SYSUTCDATETIME()
    FROM   totals
    WHERE  UnitsProduced > 0
      AND  dbo.fn_EnergyPerUnit(EnergyKwh, UnitsProduced) > MaxEnergyKwhPerUnit;
END
GO

PRINT 'Functions and procedures created.';
