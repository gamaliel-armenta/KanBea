namespace FlowDesk.Api.Models;

public sealed class Profile
{
    public Guid Id { get; init; }
    public string DisplayName { get; init; } = string.Empty;
    public string Role { get; init; } = string.Empty;
}
