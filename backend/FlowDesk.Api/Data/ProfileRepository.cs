using Dapper;
using FlowDesk.Api.Models;

namespace FlowDesk.Api.Data;

public sealed class ProfileRepository(IDbConnectionFactory connectionFactory)
{
    public async Task<Profile?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
    {
        await using var connection = await connectionFactory.OpenAsync(cancellationToken);

        return await connection.QuerySingleOrDefaultAsync<Profile>(new CommandDefinition(
            "select id, display_name, role from public.profiles where id = @id",
            new { id },
            cancellationToken: cancellationToken));
    }
}
