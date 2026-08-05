namespace Pmd.Web.Models;

// These classes are the shapes the stored procedures return, and the shapes the
// API hands to AngularJS. Property names MUST match the SQL column names exactly
// -- that is how EF Core maps a result row onto an object.
//
// C# convention is one class per file. These are 5-line data holders that are
// always read together, so they share a file on purpose. See README > Conventions.

/// <summary>One row of the dashboard. Returned by usp_GetLineStatus.</summary>
public class LineStatus
{
    public int LineId { get; set; }
    public string Code { get; set; } = "";
    public string Name { get; set; } = "";
    public int TargetUnitsPerHour { get; set; }
    public int UnitsProduced { get; set; }
    public int ScrapUnits { get; set; }
    public decimal YieldPercent { get; set; }
    public decimal EnergyKwh { get; set; }
    public decimal EnergyPerUnit { get; set; }
    public decimal WaterM3 { get; set; }
    public decimal EmissionsKg { get; set; }
    public decimal MaxScrapPercent { get; set; }
    public decimal MaxEnergyKwhPerUnit { get; set; }
    public int AlertCount { get; set; }
}

/// <summary>One hourly meter reading. Returned by fn_LineReadings.</summary>
public class Reading
{
    public DateTime ReadingHour { get; set; }
    public int UnitsProduced { get; set; }
    public decimal EnergyKwh { get; set; }
    public decimal WaterM3 { get; set; }
    public decimal EmissionsKg { get; set; }
    public decimal EnergyPerUnit { get; set; }
}

/// <summary>Scrap for one line, grouped by reason. Returned by usp_GetScrapBreakdown.</summary>
public class ScrapBreakdown
{
    public string ReasonCode { get; set; } = "";
    public string WasteStream { get; set; } = "";
    public string WasteClass { get; set; } = "";
    public string DispositionMethod { get; set; } = "";
    public int Quantity { get; set; }
    public int EventCount { get; set; }
}

/// <summary>A threshold breach found by usp_ScanThresholds.</summary>
public class Alert
{
    public string Code { get; set; } = "";
    public string Metric { get; set; } = "";
    public decimal Value { get; set; }
    public decimal Threshold { get; set; }
    public string Message { get; set; } = "";
    public DateTime RaisedAtUtc { get; set; }
}

/// <summary>Dropdown option for the scrap form.</summary>
public class WasteStreamOption
{
    public int WasteStreamId { get; set; }
    public string Name { get; set; } = "";
    public string WasteClass { get; set; } = "";
    public string Uom { get; set; } = "";
}

/// <summary>Body of POST /api/scrap. This one is written by the browser, not by SQL.</summary>
public class LogScrapRequest
{
    public int LineId { get; set; }
    public int WasteStreamId { get; set; }
    public int Quantity { get; set; }
    public string ReasonCode { get; set; } = "";
}
