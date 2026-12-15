using FlowDesk.Api.Contracts;
using FlowDesk.Api.Data;
using FlowDesk.Api.Domain;
using FlowDesk.Api.Errors;
using FlowDesk.Api.Models;

namespace FlowDesk.Api.Services;

public sealed class TaskService(TaskRepository tasks, ProfileRepository profiles)
{
    public async Task<IReadOnlyList<TaskRecord>> ListAsync(
        Guid userId,
        string? status,
        CancellationToken cancellationToken = default)
    {
        await RequireTeamMemberAsync(userId, cancellationToken);

        if (status is not null && !TaskStatuses.IsValid(status))
        {
            throw ApiException.Unprocessable("El filtro de estado no es válido.");
        }

        return await tasks.ListAsync(status, cancellationToken);
    }

    public async Task<TaskRecord> GetAsync(
        Guid userId,
        Guid taskId,
        CancellationToken cancellationToken = default)
    {
        await RequireTeamMemberAsync(userId, cancellationToken);
        return await GetTaskAsync(taskId, cancellationToken);
    }

    public async Task<TaskRecord> CreateAsync(
        Guid userId,
        CreateTaskRequest request,
        CancellationToken cancellationToken = default)
    {
        await RequireTeamMemberAsync(userId, cancellationToken);
        EnsureKind(request.Kind);
        await EnsureOwnerAsync(request.OwnerId, cancellationToken);

        return await tasks.CreateAsync(request, cancellationToken);
    }

    public async Task<TaskRecord> UpdateAsync(
        Guid userId,
        Guid taskId,
        UpdateTaskRequest request,
        CancellationToken cancellationToken = default)
    {
        await RequireTeamMemberAsync(userId, cancellationToken);
        var task = await GetTaskAsync(taskId, cancellationToken);
        if (request.Kind is not null) EnsureKind(request.Kind);
        await EnsureOwnerAsync(request.OwnerId, cancellationToken);

        var willBePending = request.Pending ?? task.Pending;
        if (task.Status == TaskStatuses.InProgress && !willBePending)
        {
            if (request.OwnerId is null)
            {
                throw ApiException.Unprocessable(
                    "Una tarea en curso no puede quedarse sin dueño.");
            }

            if (request.OwnerId != task.OwnerId)
            {
                await EnsureWipAsync(request.OwnerId.Value, task.Id, cancellationToken);
            }
        }

        if (task.Status == TaskStatuses.Done &&
            string.IsNullOrWhiteSpace(request.PrUrl) &&
            string.IsNullOrWhiteSpace(request.Evidence))
        {
            throw ApiException.Unprocessable(
                "Una tarea terminada debe conservar un PR o una evidencia de cierre.");
        }

        if (task.Status == TaskStatuses.Blocked &&
            string.IsNullOrWhiteSpace(request.BlockedReason))
        {
            throw ApiException.Unprocessable(
                "Una tarea bloqueada debe conservar el motivo del bloqueo.");
        }

        return await tasks.UpdateAsync(taskId, request, cancellationToken)
            ?? throw ApiException.NotFound("La tarea no existe o está archivada.");
    }

    public async Task<TaskRecord> TransitionAsync(
        Guid userId,
        Guid taskId,
        TransitionTaskRequest request,
        CancellationToken cancellationToken = default)
    {
        await RequireTeamMemberAsync(userId, cancellationToken);
        var task = await GetTaskAsync(taskId, cancellationToken);

        if (!TaskStatuses.IsValid(request.Status))
        {
            throw ApiException.Unprocessable("El estado destino no es válido.");
        }

        if (task.Status == request.Status)
        {
            return task;
        }

        if (!TaskStatuses.CanMove(task.Status, request.Status))
        {
            throw ApiException.Unprocessable(
                $"No se puede pasar de '{task.Status}' a '{request.Status}'.");
        }

        if (request.Status == TaskStatuses.InProgress)
        {
            await EnsureWipAsync(task.OwnerId, task.Id, cancellationToken);
        }

        if (request.Status == TaskStatuses.Done &&
            string.IsNullOrWhiteSpace(request.PrUrl) &&
            string.IsNullOrWhiteSpace(request.Evidence) &&
            string.IsNullOrWhiteSpace(task.PrUrl) &&
            string.IsNullOrWhiteSpace(task.Evidence))
        {
            throw ApiException.Unprocessable(
                "Para marcar una tarea como terminada, agrega un PR o una evidencia.");
        }

        if (request.Status == TaskStatuses.Blocked &&
            string.IsNullOrWhiteSpace(request.BlockedReason))
        {
            throw ApiException.Unprocessable(
                "Para bloquear una tarea, escribe el motivo del bloqueo.");
        }

        return await tasks.TransitionAsync(taskId, request, cancellationToken)
            ?? throw ApiException.NotFound("La tarea no existe o está archivada.");
    }

    public async Task ArchiveAsync(
        Guid userId,
        Guid taskId,
        CancellationToken cancellationToken = default)
    {
        await RequireTeamMemberAsync(userId, cancellationToken);
        var task = await GetTaskAsync(taskId, cancellationToken);

        if (task.ArchivedAt is not null)
        {
            return;
        }

        var archived = await tasks.ArchiveAsync(taskId, cancellationToken);
        if (!archived)
        {
            throw ApiException.NotFound("La tarea no existe o ya está archivada.");
        }
    }

    private async Task<TaskRecord> GetTaskAsync(Guid taskId, CancellationToken cancellationToken)
    {
        var task = await tasks.GetAsync(taskId, cancellationToken)
            ?? throw ApiException.NotFound("La tarea no existe.");

        if (task.ArchivedAt is not null)
        {
            throw ApiException.NotFound("La tarea está archivada.");
        }

        return task;
    }

    private async Task<Profile> RequireTeamMemberAsync(
        Guid userId,
        CancellationToken cancellationToken)
    {
        var profile = await profiles.GetByIdAsync(userId, cancellationToken);

        if (profile is null)
        {
            throw ApiException.Forbidden("Tu usuario no tiene un perfil en FlowDesk.");
        }

        if (profile.Role is not ("lead" or "practicante" or "desarrollador"))
        {
            throw ApiException.Forbidden(
                "Solo lead o desarrollador pueden modificar tareas. El patrón tiene vista de solo lectura.");
        }

        return profile;
    }

    private static void EnsureKind(string? kind)
    {
        if (!TaskKinds.IsValid(kind))
        {
            throw ApiException.Unprocessable(
                "El tipo debe ser frontend, backend, bug, docs, ops, qa, ux, security o data.");
        }
    }

    private async Task EnsureOwnerAsync(Guid? ownerId, CancellationToken cancellationToken)
    {
        if (ownerId is null)
        {
            return;
        }

        var owner = await profiles.GetByIdAsync(ownerId.Value, cancellationToken)
            ?? throw ApiException.Unprocessable("El dueño seleccionado no existe.");

        if (owner.Role is not ("lead" or "practicante" or "desarrollador"))
        {
            throw ApiException.Unprocessable(
                "El dueño debe ser lead o desarrollador; el patrón no puede ser dueño de tareas.");
        }
    }

    private async Task EnsureWipAsync(
        Guid? ownerId,
        Guid taskId,
        CancellationToken cancellationToken)
    {
        if (ownerId is null)
        {
            throw ApiException.Unprocessable(
                "Para mover a 'en curso' la tarea necesita un dueño asignado.");
        }

        var owner = await profiles.GetByIdAsync(ownerId.Value, cancellationToken)
            ?? throw ApiException.Unprocessable("El dueño seleccionado no existe.");

        if (owner.Role is not ("lead" or "practicante" or "desarrollador"))
        {
            throw ApiException.Unprocessable("El dueño debe ser lead o desarrollador.");
        }

        var limit = owner.Role == "lead" ? 2 : 1;
        var current = await tasks.CountInProgressAsync(ownerId.Value, taskId, cancellationToken);

        if (current >= limit)
        {
            throw ApiException.Conflict(
                $"WIP excedido: {owner.DisplayName} ya tiene {current} tarea(s) en curso " +
                $"(límite {limit} para {owner.Role}). Termina o mueve una antes de abrir otra.");
        }
    }
}
