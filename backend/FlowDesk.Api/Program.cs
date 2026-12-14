using System.Text;
using Dapper;
using FluentValidation;
using FlowDesk.Api.Auth;
using FlowDesk.Api.Data;
using FlowDesk.Api.Errors;
using FlowDesk.Api.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using Serilog;

var builder = WebApplication.CreateBuilder(args);

var supabaseUrl = builder.Configuration["Supabase:Url"]?.TrimEnd('/');
if (string.IsNullOrWhiteSpace(supabaseUrl))
{
    throw new InvalidOperationException(
        "Falta Supabase:Url. Configúrala como variable de entorno (Supabase__Url) " +
        "o en appsettings.Development.json. Ver README.md.");
}

var issuer = $"{supabaseUrl}/auth/v1";
var jwtMode = builder.Configuration["Supabase:JwtMode"]?.Trim().ToLowerInvariant() ?? "jwks";
var jwtSecret = builder.Configuration["Supabase:JwtSecret"];

if (jwtMode is not ("jwks" or "secret"))
{
    throw new InvalidOperationException(
        "Supabase:JwtMode debe ser 'jwks' (recomendado) o 'secret' (legacy).");
}

if (jwtMode == "secret" && string.IsNullOrWhiteSpace(jwtSecret))
{
    throw new InvalidOperationException(
        "Supabase:JwtMode=secret requiere Supabase:JwtSecret. " +
        "Para proyectos nuevos usa Supabase__JwtMode=jwks.");
}

builder.Host.UseSerilog((context, services, configuration) => configuration
    .ReadFrom.Configuration(context.Configuration)
    .ReadFrom.Services(services)
    .Enrich.FromLogContext());

builder.Services.AddControllers();
builder.Services.AddProblemDetails();
builder.Services.AddExceptionHandler<ApiExceptionHandler>();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddValidatorsFromAssemblyContaining<Program>();

builder.Services.AddSingleton<IDbConnectionFactory, NpgsqlConnectionFactory>();
builder.Services.AddMemoryCache();
builder.Services.AddScoped<ProfileRepository>();
builder.Services.AddScoped<TaskRepository>();
builder.Services.AddScoped<TaskService>();
builder.Services.AddScoped<MetricsRepository>();
builder.Services.AddScoped<MetricsService>();

var allowedOrigins = builder.Configuration
    .GetSection("Cors:AllowedOrigins")
    .Get<string[]>() ?? ["http://localhost:5173"];

builder.Services.AddCors(options =>
{
    options.AddPolicy("Frontend", policy =>
    {
        policy.WithOrigins(allowedOrigins)
            .AllowAnyHeader()
            .AllowAnyMethod();
    });
});

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer();

if (jwtMode == "secret")
{
    var secretBytes = Encoding.UTF8.GetBytes(jwtSecret!);
    builder.Services
        .AddOptions<JwtBearerOptions>(JwtBearerDefaults.AuthenticationScheme)
        .Configure(options =>
        {
            ConfigureJwt(options, "secret");
            options.TokenValidationParameters.IssuerSigningKey =
                new SymmetricSecurityKey(secretBytes);
        });
}
else
{
    builder.Services.AddHttpClient<SupabaseJwksConfigurationManager>(client =>
    {
        client.Timeout = TimeSpan.FromSeconds(10);
    });

    builder.Services
        .AddOptions<JwtBearerOptions>(JwtBearerDefaults.AuthenticationScheme)
        .Configure<SupabaseJwksConfigurationManager>((options, jwks) =>
        {
            ConfigureJwt(options, "jwks");
            options.ConfigurationManager = jwks;
        });
}

builder.Services.AddAuthorization();

var port = Environment.GetEnvironmentVariable("PORT");
if (!string.IsNullOrWhiteSpace(port))
{
    builder.WebHost.UseUrls($"http://0.0.0.0:{port}");
}

DefaultTypeMap.MatchNamesWithUnderscores = true;

var app = builder.Build();

app.UseSerilogRequestLogging();
app.UseExceptionHandler();
app.UseStatusCodePages();
app.UseCors("Frontend");
app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.Run();

void ConfigureJwt(JwtBearerOptions options, string mode)
{
    // El JWT de Supabase trae "sub" y "role"; no los renombramos.
    options.MapInboundClaims = false;
    options.RequireHttpsMetadata = !builder.Environment.IsDevelopment();
    options.RefreshOnIssuerKeyNotFound = true;
    options.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuerSigningKey = true,
        ValidateIssuer = true,
        ValidIssuer = issuer,
        ValidateAudience = true,
        ValidAudience = "authenticated",
        ValidateLifetime = true,
        ClockSkew = TimeSpan.FromMinutes(2),
        // En modo jwks solo aceptamos firmas asimétricas. En modo secret
        // se conserva HS256 únicamente para proyectos legacy.
        ValidAlgorithms = mode == "secret"
            ? ["HS256"]
            : ["ES256", "RS256"]
    };
}

public partial class Program { }
