using FlowDesk.Api.Auth;
using FlowDesk.Api.Contracts;
using FlowDesk.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FlowDesk.Api.Controllers;

[ApiController]
[Route("api/me")]
[Authorize]
public sealed class MeController(ProfileRepository profiles) : ControllerBase
{
    [HttpGet]
    [ProducesResponseType<MeResponse>(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<MeResponse>> Get(CancellationToken cancellationToken)
    {
        var userId = User.GetSupabaseUserId();
        if (userId is null)
        {
            return Unauthorized();
        }

        var profile = await profiles.GetByIdAsync(userId.Value, cancellationToken);
        if (profile is null)
        {
            return NotFound(new ProblemDetails
            {
                Title = "Perfil no encontrado",
                Detail = "El usuario existe en auth.users pero no tiene fila en public.profiles.",
                Status = StatusCodes.Status404NotFound
            });
        }

        var email = User.FindFirst("email")?.Value;
        return Ok(new MeResponse(profile.Id, profile.DisplayName, profile.Role, email));
    }
}
