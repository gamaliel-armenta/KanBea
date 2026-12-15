namespace FlowDesk.Api.Contracts;

public sealed record CreateTaskRequest(
    string Title,
    string? Description,
    Guid? OwnerId,
    string Kind,
    string Size,
    DateOnly? DueDate,
    string? PrUrl,
    string? Evidence,
    bool? Pending = false);

public sealed record UpdateTaskRequest(
    string Title,
    string? Description,
    Guid? OwnerId,
    string? Kind,
    string Size,
    DateOnly? DueDate,
    string? PrUrl,
    string? Evidence,
    string? BlockedReason,
    bool? Pending = null);

public sealed record TransitionTaskRequest(
    string Status,
    string? BlockedReason,
    string? PrUrl,
    string? Evidence);
