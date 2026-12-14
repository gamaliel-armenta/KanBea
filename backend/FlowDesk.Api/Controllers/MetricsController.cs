using FlowDesk.Api.Auth;
using FlowDesk.Api.Contracts;
using FlowDesk.Api.Data;
using FlowDesk.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FlowDesk.Api.Controllers;

[ApiController]
[Route("api/metrics")]
[Authorize]
public sealed class MetricsController(ProfileRepository profiles, MetricsService metrics) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<MetricsResponse>> Get(CancellationToken cancellationToken)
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
                Detail = "Tu usuario existe en Auth, pero no en public.profiles. Aplica el seed."
            });
        }

        var snapshot = await metrics.GetAsync(cancellationToken);
        return Ok(MetricsResponse.From(snapshot, forPatron: profile.Role == "patron"));
    }
}
