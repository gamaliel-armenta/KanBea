using Dapper;
using FlowDesk.Api.Models;

namespace FlowDesk.Api.Data;

/// <summary>
/// Consultas agregadas para el dashboard. Usa la conexión de servicio
/// (bypass de RLS) solo para contar, nunca para devolver detalle privado.
/// </summary>
public sealed class MetricsRepository(IDbConnectionFactory connectionFactory)
{
    private sealed class ThroughputRow
    {
        public DateTime WeekStart { get; init; }
        public int Count { get; init; }
    }

    private sealed class CycleRow
    {
        public double AverageHours { get; init; }
        public double MedianHours { get; init; }
    }

    private sealed class ReviewRow
    {
        public int WithinSla { get; init; }
        public int Completed { get; init; }
        public double AverageHours { get; init; }
    }

    private sealed class BlockedRow
    {
        public string Code { get; init; } = string.Empty;
        public string Title { get; init; } = string.Empty;
        public string? OwnerName { get; init; }
        public DateTime? BlockedSince { get; init; }
        public double Days { get; init; }
    }

    private sealed class WipRow
    {
        public string OwnerName { get; init; } = string.Empty;
        public int Count { get; init; }
    }

    public async Task<MetricsSnapshot> LoadAsync(CancellationToken cancellationToken = default)
    {
        await using var connection = await connectionFactory.OpenAsync(cancellationToken);

        var throughputRows = (await connection.QueryAsync<ThroughputRow>(new CommandDefinition(
            """
            with weeks as (
                select generate_series(
                    date_trunc('week', (now() at time zone 'utc')) - interval '7 weeks',
                    date_trunc('week', (now() at time zone 'utc')),
                    interval '1 week'
                )::date as week_start
            )
            select w.week_start,
                   count(t.id)::int as count
            from weeks w
            left join public.tasks t
              on t.status = 'done'
             and t.done_at >= w.week_start
             and t.done_at < w.week_start + interval '1 week'
            group by w.week_start
            order by w.week_start
            """,
            cancellationToken: cancellationToken))).ToList();

        var cycle = await connection.QuerySingleAsync<CycleRow>(new CommandDefinition(
            """
            select
                coalesce(avg(extract(epoch from (done_at - started_at)) / 3600.0), 0) as average_hours,
                coalesce(
                    percentile_cont(0.5) within group (
                        order by extract(epoch from (done_at - started_at)) / 3600.0
                    ),
                    0
                ) as median_hours
            from public.tasks
            where status = 'done'
              and done_at is not null
              and started_at is not null
              and done_at >= started_at
            """,
            cancellationToken: cancellationToken));

        var review = await connection.QuerySingleAsync<ReviewRow>(new CommandDefinition(
            """
            select
                count(*) filter (
                    where completed_at <= requested_at + interval '24 hours'
                )::int as within_sla,
                count(*)::int as completed,
                coalesce(avg(extract(epoch from (completed_at - requested_at)) / 3600.0), 0) as average_hours
            from public.reviews
            where completed_at is not null
              and requested_at is not null
              and status in ('approved', 'changes_requested')
            """,
            cancellationToken: cancellationToken));

        var pendingReviews = await connection.ExecuteScalarAsync<int>(new CommandDefinition(
            """
            select count(*)::int
            from public.reviews
            where status in ('pending', 'in_progress')
            """,
            cancellationToken: cancellationToken));

        var inProgress = await connection.ExecuteScalarAsync<int>(new CommandDefinition(
            """
            select count(*)::int
            from public.tasks
            where status = 'in_progress' and pending = false and archived_at is null
            """,
            cancellationToken: cancellationToken));

        var blockedRows = (await connection.QueryAsync<BlockedRow>(new CommandDefinition(
            """
            select t.code,
                   t.title,
                   p.display_name as owner_name,
                   t.blocked_since,
                   extract(epoch from (now() - t.blocked_since)) / 86400.0 as days
            from public.tasks t
            left join public.profiles p on p.id = t.owner_id
            where t.status = 'blocked' and t.pending = false and t.archived_at is null
            order by t.blocked_since asc
            """,
            cancellationToken: cancellationToken))).ToList();

        var wipRows = (await connection.QueryAsync<WipRow>(new CommandDefinition(
            """
            select p.display_name as owner_name,
                   count(t.id)::int as count
            from public.profiles p
            left join public.tasks t
              on t.owner_id = p.id
              and t.status = 'in_progress'
              and t.pending = false
             and t.archived_at is null
            where p.role in ('lead', 'practicante', 'desarrollador')
            group by p.id, p.display_name
            order by p.display_name
            """,
            cancellationToken: cancellationToken))).ToList();

        return new MetricsSnapshot(
            Throughput: throughputRows
                .Select((row) => new WeeklyThroughput(row.WeekStart, row.Count))
                .ToList(),
            CycleAverageHours: cycle.AverageHours,
            CycleMedianHours: cycle.MedianHours,
            Blocked: blockedRows
                .Select((row) => new BlockedTaskMetric(
                    row.Code,
                    row.Title,
                    row.OwnerName,
                    row.BlockedSince,
                    row.Days))
                .ToList(),
            ReviewWithinSla: review.WithinSla,
            ReviewsCompleted: review.Completed,
            ReviewAverageHours: review.AverageHours,
            PendingReviews: pendingReviews,
            InProgress: inProgress,
            WipByOwner: wipRows
                .Select((row) => new OwnerWipMetric(row.OwnerName, row.Count))
                .ToList(),
            GeneratedAt: DateTimeOffset.UtcNow);
    }
}
