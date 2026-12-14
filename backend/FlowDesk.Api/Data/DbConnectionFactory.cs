using Npgsql;

namespace FlowDesk.Api.Data;

public interface IDbConnectionFactory
{
    Task<NpgsqlConnection> OpenAsync(CancellationToken cancellationToken = default);
}

/// <summary>
/// Conexión directa a Postgres con la cadena del pooler de Supabase.
/// Se usa para health, métricas y jobs del backend.
/// </summary>
public sealed class NpgsqlConnectionFactory : IDbConnectionFactory
{
    private readonly string _connectionString;

    public NpgsqlConnectionFactory(IConfiguration configuration)
    {
        var raw = configuration.GetConnectionString("Supabase")
            ?? throw new InvalidOperationException(
                "Falta ConnectionStrings:Supabase. Configura la cadena del pooler de Supabase " +
                "(ConnectionStrings__Supabase) antes de arrancar el API.");

        _connectionString = Normalize(raw);
    }

    public async Task<NpgsqlConnection> OpenAsync(CancellationToken cancellationToken = default)
    {
        var connection = new NpgsqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);
        return connection;
    }

    /// <summary>
    /// Acepta tanto el formato clave-valor de Npgsql como una URI
    /// postgresql://usuario:password@host:puerto/db?sslmode=require.
    /// Npgsql no interpreta URIs por sí solo; se convierten aquí.
    /// </summary>
    private static string Normalize(string raw)
    {
        var value = raw.Trim();

        if (value.StartsWith("postgres://", StringComparison.OrdinalIgnoreCase) ||
            value.StartsWith("postgresql://", StringComparison.OrdinalIgnoreCase))
        {
            return FromUri(value);
        }

        try
        {
            _ = new NpgsqlConnectionStringBuilder(value);
            return value;
        }
        catch (Exception exception) when (exception is ArgumentException or FormatException)
        {
            // No se incluye el valor original: puede contener la contraseña.
            throw new InvalidOperationException(
                "ConnectionStrings:Supabase no es válida. Usa formato clave-valor " +
                "(Host=...;Port=5432;Database=...;Username=...;Password=...;SSL Mode=Require) " +
                "o una URI postgresql:// con la contraseña percent-encoded.");
        }
    }

    private static string FromUri(string raw)
    {
        Uri uri;
        try
        {
            uri = new Uri(raw, UriKind.Absolute);
        }
        catch (UriFormatException)
        {
            throw new InvalidOperationException(
                "ConnectionStrings:Supabase no es una URI válida. " +
                "Percent-encode la contraseña si contiene @, #, %, : o /.");
        }

        var userInfo = uri.UserInfo.Split(':', 2);
        if (userInfo.Length == 0 || string.IsNullOrWhiteSpace(userInfo[0]))
        {
            throw new InvalidOperationException(
                "ConnectionStrings:Supabase debe incluir usuario y contraseña en la URI.");
        }

        var builder = new NpgsqlConnectionStringBuilder
        {
            Host = uri.Host,
            Port = uri.Port > 0 ? uri.Port : 5432,
            Database = string.IsNullOrWhiteSpace(uri.AbsolutePath.Trim('/'))
                ? "postgres"
                : Uri.UnescapeDataString(uri.AbsolutePath.Trim('/')),
            Username = Uri.UnescapeDataString(userInfo[0]),
            Password = userInfo.Length > 1 ? Uri.UnescapeDataString(userInfo[1]) : null,
            ApplicationName = "FlowDesk.Api"
        };

        // Parámetros habituales de Supabase en la query de la URI.
        foreach (var pair in uri.Query.TrimStart('?').Split('&', StringSplitOptions.RemoveEmptyEntries))
        {
            var parts = pair.Split('=', 2);
            var key = Uri.UnescapeDataString(parts[0]);
            var val = parts.Length > 1 ? Uri.UnescapeDataString(parts[1]) : string.Empty;

            if (key.Equals("sslmode", StringComparison.OrdinalIgnoreCase) &&
                Enum.TryParse<SslMode>(val, true, out var sslMode))
            {
                builder.SslMode = sslMode;
            }
        }

        return builder.ConnectionString;
    }
}
