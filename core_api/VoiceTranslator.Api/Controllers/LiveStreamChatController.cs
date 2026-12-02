using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/livestreams/{streamId:guid}/chats")]
[Route("api/livestreams/{streamId:guid}/chat")]
[Route("api/live/{streamId:guid}/chats")]
[Route("api/live/{streamId:guid}/chat")]
public sealed class LiveStreamChatController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetLiveChats(Guid streamId, CancellationToken ct = default)
    {
        var chats = await dbContext.LiveStreamChats
            .AsNoTracking()
            .Where(c => c.LiveStreamId == streamId)
            .OrderBy(c => c.SentAt)
            .Take(200)
            .Select(c => new LiveStreamChatMessageDto(
                c.Id,
                c.SenderUserId,
                c.SenderName,
                c.SenderAvatar ?? string.Empty,
                c.Message,
                c.SentAt
            ))
            .ToListAsync(ct);

        return Ok(chats);
    }

    [HttpPost]
    [Authorize]
    public async Task<IActionResult> SendLiveChat(Guid streamId, [FromBody] SendLiveChatRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Message))
            return BadRequest("Message is required.");

        var streamExists = await dbContext.LiveStreams.AnyAsync(l => l.Id == streamId, ct);
        if (!streamExists)
            return NotFound("Live stream not found.");

        var userId = GetUserId();
        var user = await dbContext.Users
            .AsNoTracking()
            .Where(u => u.Id == userId)
            .Select(u => new { u.DisplayName, u.AvatarUrl })
            .FirstOrDefaultAsync(ct);

        var displayName = user?.DisplayName
                          ?? User.FindFirstValue("displayName")
                          ?? User.FindFirstValue(ClaimTypes.Name)
                          ?? "Viewer";

        var entity = new LiveStreamChatMessage
        {
            LiveStreamId = streamId,
            SenderUserId = userId,
            SenderName = displayName,
            SenderAvatar = user?.AvatarUrl,
            Message = request.Message.Trim(),
            SentAt = DateTime.UtcNow
        };

        dbContext.LiveStreamChats.Add(entity);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new LiveStreamChatMessageDto(
            entity.Id,
            entity.SenderUserId,
            entity.SenderName,
            entity.SenderAvatar ?? string.Empty,
            entity.Message,
            entity.SentAt
        ));
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) && id != Guid.Empty
            ? id
            : throw new UnauthorizedAccessException("Authenticated user id is missing.");
    }
}

public record SendLiveChatRequest(string Message);
public record LiveStreamChatMessageDto(Guid Id, Guid SenderId, string SenderName, string SenderAvatar, string Message, DateTime SentAt);
