using FlowDesk.Api.Models;

namespace FlowDesk.Api.Contracts;

public sealed record MetricsResponse(
    IReadOnlyList<WeeklyThroughputResponse> Throughput,
    int ThroughputTotal,
    double CycleAverageHours,
    double CycleMedianHours,
    IReadOnlyList<BlockedTaskResponse> Blocked,
    int BlockedCount,
    double ReviewSlaPercent,
    double ReviewAverageHours,
    int PendingReviews,
    int InProgress,
    IReadOnlyList<OwnerWipResponse> WipByOwner,
    DateTimeOffset GeneratedAt)
{
    /// <summary>
    /// El patrón recibe el agregado, pero nunca el título de una tarjeta
    /// bloqueada ni el WIP nominal por persona.
    /// </summary>
    public static MetricsResponse From(MetricsSnapshot snapshot, bool forPatron)
    {
        IReadOnlyList<BlockedTaskResponse> blocked = forPatron
            ? Array.Empty<BlockedTaskResponse>()
            : snapshot.Blocked
                .Select((task) => new BlockedTaskResponse(
                    task.Code,
                    task.Title,
                    task.OwnerName,
                    Math.Round(task.Days, 1)))
                .ToList();

        IReadOnlyList<OwnerWipResponse> wip = forPatron
            ? Array.Empty<OwnerWipResponse>()
            : snapshot.WipByOwner
                .Select((owner) => new OwnerWipResponse(owner.OwnerName, owner.Count))
                .ToList();

        return new MetricsResponse(
            Throughput: snapshot.Throughput
                .Select((week) => new WeeklyThroughputResponse(week.WeekStart, week.Count))
                .ToList(),
            ThroughputTotal: snapshot.ThroughputTotal,
            CycleAverageHours: Math.Round(snapshot.CycleAverageHours, 1),
            CycleMedianHours: Math.Round(snapshot.CycleMedianHours, 1),
            Blocked: blocked,
            BlockedCount: snapshot.Blocked.Count,
            ReviewSlaPercent: Math.Round(snapshot.ReviewSlaPercent, 0),
            ReviewAverageHours: Math.Round(snapshot.ReviewAverageHours, 1),
            PendingReviews: snapshot.PendingReviews,
            InProgress: snapshot.InProgress,
            WipByOwner: wip,
            GeneratedAt: snapshot.GeneratedAt);
    }
}

public sealed record WeeklyThroughputResponse(DateTime WeekStart, int Count);

public sealed record BlockedTaskResponse(string Code, string Title, string? OwnerName, double Days);

public sealed record OwnerWipResponse(string OwnerName, int Count);
