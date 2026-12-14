namespace FlowDesk.Api.Errors;

public sealed class ApiException : Exception
{
    public int StatusCode { get; }
    public string Title { get; }

    public ApiException(int statusCode, string title, string detail) : base(detail)
    {
        StatusCode = statusCode;
        Title = title;
    }

    public static ApiException NotFound(string detail) =>
        new(StatusCodes.Status404NotFound, "No encontrado", detail);

    public static ApiException Forbidden(string detail) =>
        new(StatusCodes.Status403Forbidden, "Acción no permitida", detail);

    public static ApiException Conflict(string detail) =>
        new(StatusCodes.Status409Conflict, "Conflicto de flujo", detail);

    public static ApiException Unprocessable(string detail) =>
        new(StatusCodes.Status422UnprocessableEntity, "Regla de negocio", detail);
}
