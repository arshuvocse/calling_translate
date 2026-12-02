using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Application.Services;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/[controller]")]
public sealed class CallsController(
    IApplicationDbContext dbContext,
    LiveTranslationProcessor translationProcessor,
    ITranslationService translationService) : ControllerBase
{
    [AllowAnonymous]
    [HttpPost("translate-text")]
    public async Task<ActionResult<TranslateTextResponse>> TranslateText(
        [FromBody] TranslateTextRequest request,
        CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(request.Text))
            return Ok(new TranslateTextResponse("", request.SourceLanguage ?? "auto", request.TargetLanguage ?? "en-US"));

        var result = await translationService.TranslateAsync(
            request.Text,
            request.SourceLanguage ?? "auto",
            request.TargetLanguage ?? "en-US",
            new TranslationContext(),
            cancellationToken);

        return Ok(new TranslateTextResponse(result.TranslatedText, result.SourceLanguage, result.TargetLanguage));
    }

    [HttpPost("test-pipeline")]
    public async Task<ActionResult<LiveAudioResponse>> TestTranslationPipeline([FromBody] LiveAudioRequest request, CancellationToken cancellationToken)
    {
        var userId = CurrentUserId();
        var normalized = request with { SenderUserId = userId };
        var response = await translationProcessor.ProcessAsync(normalized, cancellationToken);
        return Ok(response);
    }

    [HttpGet("sessions/incoming")]
    public async Task<ActionResult<IReadOnlyList<IncomingCallResponse>>> IncomingSessions(CancellationToken cancellationToken)
    {
        var userId = CurrentUserId();
        var cutoff = DateTimeOffset.UtcNow.AddSeconds(-45);
        var sessions = await dbContext.CallSessions
            .AsNoTracking()
            .Include(x => x.Participants)
            .Where(x => x.Status == "ringing" && x.StartedAt >= cutoff && x.Participants.Any(p => p.UserId == userId))
            .OrderByDescending(x => x.StartedAt)
            .Take(5)
            .ToListAsync(cancellationToken);

        var callerIds = sessions.Select(x => x.StartedByUserId).Distinct().ToArray();
        var callers = await dbContext.Users
            .AsNoTracking()
            .Where(x => callerIds.Contains(x.Id))
            .ToDictionaryAsync(x => x.Id, cancellationToken);

        var response = sessions
            .Where(x => x.StartedByUserId != userId)
            .Select(x =>
            {
                var receiver = x.Participants.First(p => p.UserId == userId);
                callers.TryGetValue(x.StartedByUserId, out var caller);
                return new IncomingCallResponse(
                    x.Id,
                    x.StartedByUserId,
                    caller?.DisplayName ?? "Unknown caller",
                    receiver.SourceLanguage,
                    receiver.TargetLanguage,
                    x.IsVideo);
            })
            .ToArray();

        return Ok(response);
    }

    [HttpPost("sessions")]
    public async Task<ActionResult<CallSessionResponse>> CreateSession(CreateCallSessionRequest request, CancellationToken cancellationToken)
    {
        var callerUserId = CurrentUserId();
        if (request.ParticipantUserId == Guid.Empty || request.ParticipantUserId == callerUserId)
            return BadRequest("A valid callee user id is required.");

        var session = new CallSession
        {
            StartedByUserId = callerUserId,
            Status = "live",
            Participants =
            [
                new CallParticipant
                {
                    UserId = callerUserId,
                    SourceLanguage = request.SourceLanguage,
                    TargetLanguage = request.TargetLanguage
                },
                new CallParticipant
                {
                    UserId = request.ParticipantUserId,
                    SourceLanguage = request.TargetLanguage,
                    TargetLanguage = request.SourceLanguage
                }
            ]
        };

        dbContext.CallSessions.Add(session);
        await dbContext.SaveChangesAsync(cancellationToken);
        return Ok(new CallSessionResponse(session.Id, session.Status));
    }

    [HttpPost("sessions/end")]
    public async Task<IActionResult> EndSession(EndCallRequest request, CancellationToken cancellationToken)
    {
        var userId = CurrentUserId();
        var session = await dbContext.CallSessions
            .Include(x => x.Participants)
            .FirstOrDefaultAsync(x => x.Id == request.CallSessionId, cancellationToken);
        if (session is null) return NotFound();

        if (session.StartedByUserId != userId && !session.Participants.Any(p => p.UserId == userId))
            return Forbid();

        session.Status = "ended";
        session.EndedAt = DateTimeOffset.UtcNow;
        await dbContext.SaveChangesAsync(cancellationToken);
        return Ok(new CallSessionResponse(session.Id, session.Status));
    }

    private Guid CurrentUserId()
    {
        var value = User.FindFirstValue(JwtRegisteredClaimNames.Sub)
            ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(value, out var userId) ? userId : throw new UnauthorizedAccessException("Authenticated user id is missing.");
    }
}

public sealed record IncomingCallResponse(
    Guid CallSessionId,
    Guid CallerUserId,
    string CallerDisplayName,
    string SourceLanguage,
    string TargetLanguage,
    bool IsVideo = false);

public sealed record TranslateTextRequest(string? Text, string? SourceLanguage, string? TargetLanguage);
public sealed record TranslateTextResponse(string TranslatedText, string SourceLanguage, string TargetLanguage);
