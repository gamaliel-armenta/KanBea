using Dapper;
using FlowDesk.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Npgsql;

namespace FlowDesk.Api.Controllers;

[ApiController]
[Route("health")]
[AllowAnonymous]
public sealed class HealthController(
    IDbConnectionFactory db,
    ILogger<HealthController> logger) : ControllerBase
{
    [HttpGet]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status503ServiceUnavailable)]
    public async Task<IActionResult> Get(CancellationToken cancellationToken)
    {
        try
        {
            await using var connection = await db.OpenAsync(cancellationToken);
            await connection.ExecuteScalarAsync<int>(new CommandDefinition(
                "select 1",
                cancellationToken: cancellationToken));

            return Ok(new
            {
                status = "ok",
                database = "up",
                utc = DateTimeOffset.UtcNow
            });
        }
        catch (Exception exception)
        {
            // Nunca loguear la excepción completa: algunos errores de Npgsql
            // incluyen la cadena de conexión con la contraseña.
            var detail = exception switch
            {
                PostgresException postgres => $"SqlState={postgres.SqlState}; {postgres.MessageText}",
                NpgsqlException => exception.GetType().Name,
                _ => exception.GetType().Name
            };

            logger.LogError("El health check de base de datos falló ({Detail})", detail);

            return StatusCode(StatusCodes.Status503ServiceUnavailable, new
            {
                status = "degraded",
                database = "down",
                utc = DateTimeOffset.UtcNow
            });
        }
    }
}
