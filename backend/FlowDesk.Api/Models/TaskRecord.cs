namespace FlowDesk.Api.Models;

public sealed class TaskRecord
{
    public Guid Id { get; init; }
    public string Code { get; init; } = string.Empty;
    public string Title { get; init; } = string.Empty;
    public string Description { get; init; } = string.Empty;
    public string Status { get; init; } = string.Empty;
    public string Kind { get; init; } = "frontend";
    public Guid? OwnerId { get; init; }
    public string Size { get; init; } = string.Empty;
    public DateOnly? DueDate { get; init; }
    public DateTime? StartedAt { get; init; }
    public string? BlockedReason { get; init; }
    public DateTime? BlockedSince { get; init; }
    public string? PrUrl { get; init; }
    public string? Evidence { get; init; }
    public bool Pending { get; init; }
    public DateTime CreatedAt { get; init; }
    public DateTime MovedAt { get; init; }
    public DateTime? DoneAt { get; init; }
    public DateTime? ArchivedAt { get; init; }
}
