using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;

namespace FlowDesk.Api.Errors;

public sealed class ApiExceptionHandler(ILogger<ApiExceptionHandler> logger) : IExceptionHandler
{
    public async ValueTask<bool> TryHandleAsync(
        HttpContext httpContext,
        Exception exception,
        CancellationToken cancellationToken)
    {
        if (exception is not ApiException api)
        {
            return false;
        }

        logger.LogWarning(api, "Petición rechazada: {Detail}", api.Message);

        httpContext.Response.StatusCode = api.StatusCode;

        await httpContext.Response.WriteAsJsonAsync(
            new ProblemDetails
            {
                Status = api.StatusCode,
                Title = api.Title,
                Detail = api.Message,
                Instance = httpContext.Request.Path
            },
            cancellationToken);

        return true;
    }
}
