using FluentValidation;
using FlowDesk.Api.Auth;
using FlowDesk.Api.Contracts;
using FlowDesk.Api.Models;
using FlowDesk.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FlowDesk.Api.Controllers;

[ApiController]
[Route("api/tasks")]
[Authorize]
public sealed class TasksController(
    TaskService taskService,
    IValidator<CreateTaskRequest> createValidator,
    IValidator<UpdateTaskRequest> updateValidator,
    IValidator<TransitionTaskRequest> transitionValidator) : ControllerBase
{
    private Guid? UserId => User.GetSupabaseUserId();

    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<TaskRecord>>> List(
        [FromQuery] string? status,
        CancellationToken cancellationToken)
    {
        if (UserId is not Guid userId) return Unauthorized();

        return Ok(await taskService.ListAsync(userId, status, cancellationToken));
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<TaskRecord>> Get(
        Guid id,
        CancellationToken cancellationToken)
    {
        if (UserId is not Guid userId) return Unauthorized();

        return Ok(await taskService.GetAsync(userId, id, cancellationToken));
    }

    [HttpPost]
    public async Task<ActionResult<TaskRecord>> Create(
        [FromBody] CreateTaskRequest request,
        CancellationToken cancellationToken)
    {
        var validation = await createValidator.ValidateAsync(request, cancellationToken);
        if (!validation.IsValid)
        {
            return ValidationProblem(new ValidationProblemDetails(validation.ToDictionary())
            {
                Status = StatusCodes.Status400BadRequest
            });
        }

        if (UserId is not Guid userId) return Unauthorized();

        var created = await taskService.CreateAsync(userId, request, cancellationToken);
        return CreatedAtAction(nameof(Get), new { id = created.Id }, created);
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<TaskRecord>> Update(
        Guid id,
        [FromBody] UpdateTaskRequest request,
        CancellationToken cancellationToken)
    {
        var validation = await updateValidator.ValidateAsync(request, cancellationToken);
        if (!validation.IsValid)
        {
            return ValidationProblem(new ValidationProblemDetails(validation.ToDictionary())
            {
                Status = StatusCodes.Status400BadRequest
            });
        }

        if (UserId is not Guid userId) return Unauthorized();

        return Ok(await taskService.UpdateAsync(userId, id, request, cancellationToken));
    }

    [HttpPost("{id:guid}/transition")]
    public async Task<ActionResult<TaskRecord>> Transition(
        Guid id,
        [FromBody] TransitionTaskRequest request,
        CancellationToken cancellationToken)
    {
        var validation = await transitionValidator.ValidateAsync(request, cancellationToken);
        if (!validation.IsValid)
        {
            return ValidationProblem(new ValidationProblemDetails(validation.ToDictionary())
            {
                Status = StatusCodes.Status400BadRequest
            });
        }

        if (UserId is not Guid userId) return Unauthorized();

        return Ok(await taskService.TransitionAsync(userId, id, request, cancellationToken));
    }

    [HttpPost("{id:guid}/archive")]
    public async Task<IActionResult> Archive(Guid id, CancellationToken cancellationToken)
    {
        if (UserId is not Guid userId) return Unauthorized();

        await taskService.ArchiveAsync(userId, id, cancellationToken);
        return NoContent();
    }
}
