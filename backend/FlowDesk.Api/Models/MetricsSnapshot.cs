namespace FlowDesk.Api.Models;

/// <summary>
/// Agregados de flujo. No contiene datos personales de productividad:
/// solo WIP por persona mientras la tarjeta está en curso.
/// </summary>
public sealed record MetricsSnapshot(
    IReadOnlyList<WeeklyThroughput> Throughput,
    double CycleAverageHours,
    double CycleMedianHours,
    IReadOnlyList<BlockedTaskMetric> Blocked,
    int ReviewWithinSla,
    int ReviewsCompleted,
    double ReviewAverageHours,
    int PendingReviews,
    int InProgress,
    IReadOnlyList<OwnerWipMetric> WipByOwner,
    DateTimeOffset GeneratedAt)
{
    public int ThroughputTotal => Throughput.Sum((week) => week.Count);

    public double ReviewSlaPercent =>
        ReviewsCompleted == 0 ? 0 : (double)ReviewWithinSla / ReviewsCompleted * 100;
}

public sealed record WeeklyThroughput(DateTime WeekStart, int Count);

public sealed record BlockedTaskMetric(
    string Code,
    string Title,
    string? OwnerName,
    DateTime? BlockedSince,
    double Days);

public sealed record OwnerWipMetric(string OwnerName, int Count);
