namespace FlowDesk.Api.Domain;

/// <summary>
/// Estados y transiciones permitidas. La base de datos guarda el estado como texto,
/// pero la regla de flujo vive aquí para que no dependa de la UI.
/// </summary>
public static class TaskStatuses
{
    public const string Backlog = "backlog";
    public const string Ready = "ready";
    public const string InProgress = "in_progress";
    public const string Blocked = "blocked";
    public const string InReview = "in_review";
    public const string Done = "done";

    private static readonly Dictionary<string, string[]> AllowedMoves = new(StringComparer.Ordinal)
    {
        [Backlog] = [Ready, InProgress, Blocked],
        [Ready] = [Backlog, InProgress, Blocked],
        [InProgress] = [Ready, InReview, Blocked],
        [InReview] = [InProgress, Done, Blocked],
        [Blocked] = [Backlog, Ready, InProgress, InReview],
        [Done] = [InProgress]
    };

    public static bool IsValid(string? status) =>
        status is not null && AllowedMoves.ContainsKey(status);

    public static bool CanMove(string from, string to) =>
        AllowedMoves.TryGetValue(from, out var targets) &&
        targets.Contains(to, StringComparer.Ordinal);
}
