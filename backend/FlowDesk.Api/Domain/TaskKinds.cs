namespace FlowDesk.Api.Domain;

/// <summary>
/// Tipos de tarjeta. El prefijo del código lo aplica la base de datos
/// (FT, BK, BUG, DOC, OPS, QA, UX, SEC, DATA).
/// </summary>
public static class TaskKinds
{
    public static readonly string[] All =
    [
        "frontend", "backend", "bug", "docs", "ops", "qa", "ux", "security", "data"
    ];

    public static bool IsValid(string? kind) =>
        kind is not null && All.Contains(kind, StringComparer.Ordinal);
}
