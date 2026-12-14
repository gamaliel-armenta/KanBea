using FluentValidation;
using FlowDesk.Api.Contracts;
using FlowDesk.Api.Domain;

namespace FlowDesk.Api.Validators;

internal static class TaskValidationRules
{
    public static bool IsHttpUrl(string? value)
    {
        if (string.IsNullOrWhiteSpace(value)) return false;
        return Uri.TryCreate(value, UriKind.Absolute, out var uri) &&
               (uri.Scheme == Uri.UriSchemeHttp || uri.Scheme == Uri.UriSchemeHttps);
    }

    public static bool IsSize(string? value) => value is "S" or "M" or "L";

    public static bool IsKind(string? value) => TaskKinds.IsValid(value);
}

public sealed class CreateTaskRequestValidator : AbstractValidator<CreateTaskRequest>
{
    public CreateTaskRequestValidator()
    {
        RuleFor(x => x.Title)
            .NotEmpty().WithMessage("El título es obligatorio.")
            .MaximumLength(200).WithMessage("El título no puede superar 200 caracteres.");

        RuleFor(x => x.Description)
            .MaximumLength(10_000).WithMessage("La descripción no puede superar 10 000 caracteres.");

        RuleFor(x => x.Kind)
            .Must(TaskValidationRules.IsKind)
            .WithMessage("El tipo de tarjeta no es válido.");

        RuleFor(x => x.Size)
            .Must(TaskValidationRules.IsSize)
            .WithMessage("El tamaño debe ser S, M o L.");

        RuleFor(x => x.PrUrl)
            .MaximumLength(500).WithMessage("La URL del PR no puede superar 500 caracteres.")
            .Must(TaskValidationRules.IsHttpUrl).WithMessage("El PR debe ser una URL http(s) válida.")
            .When(x => !string.IsNullOrWhiteSpace(x.PrUrl));

        RuleFor(x => x.Evidence)
            .MaximumLength(2_000).WithMessage("La evidencia no puede superar 2 000 caracteres.");
    }
}

public sealed class UpdateTaskRequestValidator : AbstractValidator<UpdateTaskRequest>
{
    public UpdateTaskRequestValidator()
    {
        RuleFor(x => x.Title)
            .NotEmpty().WithMessage("El título es obligatorio.")
            .MaximumLength(200).WithMessage("El título no puede superar 200 caracteres.");

        RuleFor(x => x.Description)
            .MaximumLength(10_000).WithMessage("La descripción no puede superar 10 000 caracteres.");

        RuleFor(x => x.Kind)
            .Must(TaskValidationRules.IsKind)
            .When(x => x.Kind is not null)
            .WithMessage("El tipo de tarjeta no es válido.");

        RuleFor(x => x.Size)
            .Must(TaskValidationRules.IsSize)
            .WithMessage("El tamaño debe ser S, M o L.");

        RuleFor(x => x.PrUrl)
            .MaximumLength(500).WithMessage("La URL del PR no puede superar 500 caracteres.")
            .Must(TaskValidationRules.IsHttpUrl).WithMessage("El PR debe ser una URL http(s) válida.")
            .When(x => !string.IsNullOrWhiteSpace(x.PrUrl));

        RuleFor(x => x.Evidence)
            .MaximumLength(2_000).WithMessage("La evidencia no puede superar 2 000 caracteres.");

        RuleFor(x => x.BlockedReason)
            .MaximumLength(1_000).WithMessage("El motivo del bloqueo no puede superar 1 000 caracteres.");
    }
}

public sealed class TransitionTaskRequestValidator : AbstractValidator<TransitionTaskRequest>
{
    public TransitionTaskRequestValidator()
    {
        RuleFor(x => x.Status)
            .Must(TaskStatuses.IsValid)
            .WithMessage("El estado destino no es válido.");

        RuleFor(x => x.BlockedReason)
            .MaximumLength(1_000).WithMessage("El motivo del bloqueo no puede superar 1 000 caracteres.");

        RuleFor(x => x.PrUrl)
            .MaximumLength(500).WithMessage("La URL del PR no puede superar 500 caracteres.")
            .Must(TaskValidationRules.IsHttpUrl).WithMessage("El PR debe ser una URL http(s) válida.")
            .When(x => !string.IsNullOrWhiteSpace(x.PrUrl));

        RuleFor(x => x.Evidence)
            .MaximumLength(2_000).WithMessage("La evidencia no puede superar 2 000 caracteres.");
    }
}
