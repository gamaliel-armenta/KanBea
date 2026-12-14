using System.Security.Claims;

namespace FlowDesk.Api.Auth;

public static class ClaimsPrincipalExtensions
{
    public static Guid? GetSupabaseUserId(this ClaimsPrincipal principal)
    {
        var raw = principal.FindFirstValue("sub")
            ?? principal.FindFirstValue(ClaimTypes.NameIdentifier);

        return Guid.TryParse(raw, out var id) ? id : null;
    }
}
