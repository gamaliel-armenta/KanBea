using Microsoft.IdentityModel.Protocols;
using Microsoft.IdentityModel.Protocols.OpenIdConnect;
using Microsoft.IdentityModel.Tokens;

namespace FlowDesk.Api.Auth;

/// <summary>
/// Carga y cachea el JWKS de Supabase Auth. Se usa en proyectos con
/// signing keys asimétricas (ES256/RS256), que es el modo recomendado
/// para proyectos nuevos. La caché es de 10 minutos, igual que la del
/// edge de Supabase; no se cachea más para no retrasar una revocación.
/// </summary>
public sealed class SupabaseJwksConfigurationManager : IConfigurationManager<OpenIdConnectConfiguration>
{
    private static readonly TimeSpan CacheLifetime = TimeSpan.FromMinutes(10);

    private readonly HttpClient _httpClient;
    private readonly ILogger<SupabaseJwksConfigurationManager> _logger;
    private readonly SemaphoreSlim _lock = new(1, 1);

    private OpenIdConnectConfiguration? _configuration;
    private DateTimeOffset _expiresAt = DateTimeOffset.MinValue;
    private int _refreshRequested;

    public SupabaseJwksConfigurationManager(
        HttpClient httpClient,
        ILogger<SupabaseJwksConfigurationManager> logger,
        IConfiguration configuration,
        IHostEnvironment environment)
    {
        _httpClient = httpClient;
        _logger = logger;

        var supabaseUrl = configuration["Supabase:Url"]?.TrimEnd('/');
        if (string.IsNullOrWhiteSpace(supabaseUrl))
        {
            throw new InvalidOperationException("Falta Supabase:Url para cargar el JWKS.");
        }

        var configuredJwksUrl = configuration["Supabase:JwksUrl"];
        JwksUrl = string.IsNullOrWhiteSpace(configuredJwksUrl)
            ? $"{supabaseUrl}/auth/v1/.well-known/jwks.json"
            : configuredJwksUrl;

        var isHttps = Uri.TryCreate(JwksUrl, UriKind.Absolute, out var uri)
            && uri.Scheme == Uri.UriSchemeHttps;
        var isLocalHttp = environment.IsDevelopment()
            && uri is not null
            && uri.Scheme == Uri.UriSchemeHttp
            && uri.IsLoopback;

        if (!isHttps && !isLocalHttp)
        {
            throw new InvalidOperationException(
                "Supabase:JwksUrl debe ser una URL HTTPS absoluta " +
                "(en Development se permite http://localhost para Supabase CLI).");
        }
    }

    public string JwksUrl { get; }

    public async Task<OpenIdConnectConfiguration> GetConfigurationAsync(CancellationToken cancel)
    {
        var forceRefresh = Interlocked.Exchange(ref _refreshRequested, 0) == 1;

        if (!forceRefresh && _configuration is not null && DateTimeOffset.UtcNow < _expiresAt)
        {
            return _configuration;
        }

        await _lock.WaitAsync(cancel);
        try
        {
            forceRefresh = Interlocked.Exchange(ref _refreshRequested, 0) == 1;
            if (!forceRefresh && _configuration is not null && DateTimeOffset.UtcNow < _expiresAt)
            {
                return _configuration;
            }

            using var response = await _httpClient.GetAsync(JwksUrl, cancel);
            response.EnsureSuccessStatusCode();

            var json = await response.Content.ReadAsStringAsync(cancel);
            var jwks = new JsonWebKeySet(json);
            var keys = jwks.GetSigningKeys();

            if (keys.Count == 0)
            {
                throw new InvalidOperationException(
                    $"El JWKS de Supabase ({JwksUrl}) no contiene claves de firma. " +
                    "Activa una signing key asimétrica en el dashboard de Supabase " +
                    "o usa Supabase__JwtMode=secret solo para proyectos legacy.");
            }

            var configuration = new OpenIdConnectConfiguration();
            foreach (var key in keys)
            {
                configuration.SigningKeys.Add(key);
            }

            _configuration = configuration;
            _expiresAt = DateTimeOffset.UtcNow.Add(CacheLifetime);

            _logger.LogInformation(
                "JWKS de Supabase cargado: {KeyCount} clave(s); se refresca a las {ExpiresAt:O}.",
                keys.Count,
                _expiresAt);

            return configuration;
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogError(ex, "No se pudo cargar el JWKS de Supabase desde {JwksUrl}.", JwksUrl);
            throw;
        }
        finally
        {
            _lock.Release();
        }
    }

    public void RequestRefresh()
    {
        Interlocked.Exchange(ref _refreshRequested, 1);
    }
}
