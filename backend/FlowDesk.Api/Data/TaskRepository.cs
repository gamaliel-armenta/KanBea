using Dapper;
using FlowDesk.Api.Contracts;
using FlowDesk.Api.Data;
using FlowDesk.Api.Models;

namespace FlowDesk.Api.Data;

public sealed class TaskRepository(IDbConnectionFactory connectionFactory)
{
    private const string Columns =
        "id, code, title, description, status, kind, owner_id, size, due_date, started_at, " +
        "blocked_reason, blocked_since, pr_url, evidence, pending, created_at, moved_at, done_at, archived_at";

    public async Task<IReadOnlyList<TaskRecord>> ListAsync(
        string? status,
        CancellationToken cancellationToken = default)
    {
        await using var connection = await connectionFactory.OpenAsync(cancellationToken);

        var rows = await connection.QueryAsync<TaskRecord>(new CommandDefinition(
            $"""
            select {Columns}
            from public.tasks
            where archived_at is null
              and (@Status is null or status = @Status)
            order by moved_at asc
            """,
            new { Status = status },
            cancellationToken: cancellationToken));

        return rows.ToList();
    }

    public async Task<TaskRecord?> GetAsync(Guid id, CancellationToken cancellationToken = default)
    {
        await using var connection = await connectionFactory.OpenAsync(cancellationToken);

        return await connection.QuerySingleOrDefaultAsync<TaskRecord>(new CommandDefinition(
            $"select {Columns} from public.tasks where id = @Id",
            new { Id = id },
            cancellationToken: cancellationToken));
    }

    public async Task<TaskRecord> CreateAsync(
        CreateTaskRequest request,
        CancellationToken cancellationToken = default)
    {
        await using var connection = await connectionFactory.OpenAsync(cancellationToken);

        return await connection.QuerySingleAsync<TaskRecord>(new CommandDefinition(
            $"""
            insert into public.tasks (title, description, owner_id, kind, size, due_date, pr_url, evidence, pending)
            values (@Title, @Description, @OwnerId, @Kind, @Size, @DueDate, @PrUrl, @Evidence, @Pending)
            returning {Columns}
            """,
            new
            {
                request.Title,
                Description = request.Description ?? string.Empty,
                request.OwnerId,
                request.Kind,
                request.Size,
                request.DueDate,
                request.PrUrl,
                request.Evidence,
                Pending = request.Pending ?? false
            },
            cancellationToken: cancellationToken));
    }

    public async Task<TaskRecord?> UpdateAsync(
        Guid id,
        UpdateTaskRequest request,
        CancellationToken cancellationToken = default)
    {
        await using var connection = await connectionFactory.OpenAsync(cancellationToken);

        return await connection.QuerySingleOrDefaultAsync<TaskRecord>(new CommandDefinition(
            $"""
            update public.tasks
            set title = @Title,
                description = @Description,
                owner_id = @OwnerId,
                kind = coalesce(@Kind, kind),
                size = @Size,
                due_date = @DueDate,
                pr_url = @PrUrl,
                evidence = @Evidence,
                pending = coalesce(@Pending, pending),
                blocked_reason = case
                    when status = 'blocked' then @BlockedReason
                    else blocked_reason
                end
            where id = @Id
              and archived_at is null
            returning {Columns}
            """,
            new
            {
                Id = id,
                request.Title,
                Description = request.Description ?? string.Empty,
                request.OwnerId,
                request.Kind,
                request.Size,
                request.DueDate,
                request.PrUrl,
                request.Evidence,
                request.Pending,
                request.BlockedReason
            },
            cancellationToken: cancellationToken));
    }

    public async Task<TaskRecord?> TransitionAsync(
        Guid id,
        TransitionTaskRequest request,
        CancellationToken cancellationToken = default)
    {
        await using var connection = await connectionFactory.OpenAsync(cancellationToken);

        return await connection.QuerySingleOrDefaultAsync<TaskRecord>(new CommandDefinition(
            $"""
            update public.tasks
            set status = @Status,
                blocked_reason = @BlockedReason,
                pr_url = coalesce(@PrUrl, pr_url),
                evidence = coalesce(@Evidence, evidence)
            where id = @Id
              and archived_at is null
            returning {Columns}
            """,
            new
            {
                Id = id,
                request.Status,
                request.BlockedReason,
                request.PrUrl,
                request.Evidence
            },
            cancellationToken: cancellationToken));
    }

    public async Task<bool> ArchiveAsync(Guid id, CancellationToken cancellationToken = default)
    {
        await using var connection = await connectionFactory.OpenAsync(cancellationToken);

        var affected = await connection.ExecuteAsync(new CommandDefinition(
            """
            update public.tasks
            set archived_at = now()
            where id = @Id
              and archived_at is null
            """,
            new { Id = id },
            cancellationToken: cancellationToken));

        return affected > 0;
    }

    public async Task<int> CountInProgressAsync(
        Guid ownerId,
        Guid? excludeTaskId,
        CancellationToken cancellationToken = default)
    {
        await using var connection = await connectionFactory.OpenAsync(cancellationToken);

        return await connection.ExecuteScalarAsync<int>(new CommandDefinition(
            """
            select count(*)::int
            from public.tasks
            where status = 'in_progress'
              and pending = false
              and owner_id = @OwnerId
              and (@ExcludeTaskId is null or id <> @ExcludeTaskId)
              and archived_at is null
            """,
            new { OwnerId = ownerId, ExcludeTaskId = excludeTaskId },
            cancellationToken: cancellationToken));
    }
}
