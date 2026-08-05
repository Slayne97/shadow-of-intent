namespace Pmd.Web.Models;

// Environment, Health & Safety shapes (ISO 14001 / ISO 45001).

/// <summary>One waste stream in the register. Returned by usp_GetWasteSummary.</summary>
public class WasteSummary
{
    public string WasteStream { get; set; } = "";
    public string WasteClass { get; set; } = "";       // Hazardous | NonHazardous | Recyclable
    public string Uom { get; set; } = "";
    public string DispositionMethod { get; set; } = "";
    public string IsoReference { get; set; } = "";
    public int Quantity { get; set; }
    public int EventCount { get; set; }
}

/// <summary>A safety or disposition event.</summary>
public class EhsEvent
{
    public DateTime OccurredAt { get; set; }
    public string Code { get; set; } = "";             // line code
    public string EventType { get; set; } = "";        // NearMiss | Spill | Injury | WasteDisposal
    public string Severity { get; set; } = "";
    public string Description { get; set; } = "";
}
