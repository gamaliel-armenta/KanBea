namespace FlowDesk.Api.Contracts;

public sealed record MeResponse(Guid Id, string DisplayName, string Role, string? Email);
