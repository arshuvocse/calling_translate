using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class ChatController(IApplicationDbContext dbContext, ITranslationService translationService) : ControllerBase
{
    [HttpGet("history/{otherUserId:guid}")]
    public async Task<IActionResult> GetChatHistory(Guid otherUserId, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var messages = await dbContext.ChatMessages
            .AsNoTracking()
            .Where(x => !x.IsDeleted &&
                        ((x.SenderUserId == currentUserId && x.RecipientUserId == otherUserId) ||
                         (x.SenderUserId == otherUserId && x.RecipientUserId == currentUserId)))
            .OrderBy(x => x.CreatedAt)
            .Select(x => new ChatMessageExtendedResponse(
                x.Id,
                x.SenderUserId,
                x.RecipientUserId,
                x.GroupId,
                x.Message,
                x.MessageType,
                x.MediaUrl,
                x.ClientMessageId,
                x.DeliveryStatus,
                x.DeliveredAt,
                x.ReadAt,
                x.ReplyToMessageId,
                x.IsEdited,
                x.EditedAt,
                x.IsDeleted,
                x.VoiceDurationSeconds,
                x.FileName,
                x.FileSize,
                x.SourceLanguage,
                x.TargetLanguage,
                x.TranslatedMessage,
                x.CreatedAt
            ))
            .ToListAsync(cancellationToken);

        return Ok(messages);
    }

    [HttpPost("send")]
    public async Task<IActionResult> SendMessage([FromBody] SendMessageExtendedRequest request, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(request.Message) && string.IsNullOrWhiteSpace(request.MediaUrl))
            return BadRequest("Message or media URL is required.");

        var senderUserId = GetUserId();

        // 1. Idempotency Check: prevent duplicate insertions from offline queue retry
        if (!string.IsNullOrWhiteSpace(request.ClientMessageId))
        {
            var existing = await dbContext.ChatMessages
                .AsNoTracking()
                .FirstOrDefaultAsync(x => x.SenderUserId == senderUserId && x.ClientMessageId == request.ClientMessageId, cancellationToken);

            if (existing is not null)
            {
                return Ok(MapToResponse(existing));
            }
        }

        var senderUser = await dbContext.Users.FindAsync(new object[] { senderUserId }, cancellationToken);
        var sourceLang = senderUser?.PreferredSourceLanguage ?? "en";
        var targetLang = "bn";

        if (request.RecipientUserId.HasValue && request.RecipientUserId.Value != Guid.Empty)
        {
            var recipientUser = await dbContext.Users.FindAsync(new object[] { request.RecipientUserId.Value }, cancellationToken);
            targetLang = !string.IsNullOrWhiteSpace(recipientUser?.PreferredSourceLanguage)
                ? recipientUser.PreferredSourceLanguage
                : (recipientUser?.PreferredTargetLanguage ?? "bn");
        }

        string? translatedText = null;
        if (!string.IsNullOrWhiteSpace(request.Message) && request.MessageType?.ToLowerInvariant() != "audio")
        {
            translatedText = await translationService.TranslateAsync(request.Message, sourceLang, targetLang, cancellationToken);
        }

        var message = new ChatMessage
        {
            SenderUserId = senderUserId,
            RecipientUserId = request.RecipientUserId,
            GroupId = request.GroupId,
            Message = request.Message ?? string.Empty,
            MessageType = request.MessageType ?? "Text",
            MediaUrl = request.MediaUrl,
            ClientMessageId = request.ClientMessageId ?? Guid.NewGuid().ToString("N"),
            DeliveryStatus = "Sent",
            ReplyToMessageId = request.ReplyToMessageId,
            VoiceDurationSeconds = request.VoiceDurationSeconds,
            FileName = request.FileName,
            FileSize = request.FileSize,
            SourceLanguage = sourceLang,
            TargetLanguage = targetLang,
            TranslatedMessage = translatedText,
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.ChatMessages.Add(message);
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(MapToResponse(message));
    }

    [HttpPost("batch-sync")]
    public async Task<ActionResult<BatchSyncResponse>> BatchSync([FromBody] BatchSyncRequest request, CancellationToken cancellationToken)
    {
        if (request.Messages == null || request.Messages.Count == 0)
            return Ok(new BatchSyncResponse([], DateTimeOffset.UtcNow));

        var senderUserId = GetUserId();
        var clientIds = request.Messages.Select(m => m.ClientMessageId).Where(id => !string.IsNullOrWhiteSpace(id)).ToList();

        var existingMap = await dbContext.ChatMessages
            .Where(x => x.SenderUserId == senderUserId && clientIds.Contains(x.ClientMessageId!))
            .ToDictionaryAsync(x => x.ClientMessageId!, x => x, cancellationToken);

        var syncResults = new List<BatchSyncResultItem>();
        var newMessages = new List<ChatMessage>();

        foreach (var item in request.Messages)
        {
            if (existingMap.TryGetValue(item.ClientMessageId, out var existing))
            {
                syncResults.Add(new BatchSyncResultItem(item.ClientMessageId, existing.Id, "AlreadySynced", existing.CreatedAt));
                continue;
            }

            var msg = new ChatMessage
            {
                SenderUserId = senderUserId,
                RecipientUserId = item.RecipientUserId,
                GroupId = item.GroupId,
                Message = item.Message ?? string.Empty,
                MessageType = item.MessageType ?? "Text",
                MediaUrl = item.MediaUrl,
                ClientMessageId = item.ClientMessageId,
                DeliveryStatus = "Sent",
                ReplyToMessageId = item.ReplyToMessageId,
                VoiceDurationSeconds = item.VoiceDurationSeconds,
                CreatedAt = item.ClientTimestamp != default ? item.ClientTimestamp : DateTimeOffset.UtcNow
            };

            newMessages.Add(msg);
        }

        if (newMessages.Count > 0)
        {
            dbContext.ChatMessages.AddRange(newMessages);
            await dbContext.SaveChangesAsync(cancellationToken);

            foreach (var m in newMessages)
            {
                syncResults.Add(new BatchSyncResultItem(m.ClientMessageId!, m.Id, "Synced", m.CreatedAt));
            }
        }

        return Ok(new BatchSyncResponse(syncResults, DateTimeOffset.UtcNow));
    }

    [HttpPost("delivery-status")]
    public async Task<IActionResult> UpdateDeliveryStatus([FromBody] UpdateDeliveryStatusRequest request, CancellationToken cancellationToken)
    {
        if (request.MessageIds == null || request.MessageIds.Count == 0)
            return BadRequest("MessageIds list is required.");

        var messages = await dbContext.ChatMessages
            .Where(x => request.MessageIds.Contains(x.Id))
            .ToListAsync(cancellationToken);

        var now = DateTimeOffset.UtcNow;
        foreach (var msg in messages)
        {
            if (request.Status == "Read")
            {
                msg.DeliveryStatus = "Read";
                msg.ReadAt ??= now;
                msg.DeliveredAt ??= now;
            }
            else if (request.Status == "Delivered" && msg.DeliveryStatus != "Read")
            {
                msg.DeliveryStatus = "Delivered";
                msg.DeliveredAt ??= now;
            }
        }

        await dbContext.SaveChangesAsync(cancellationToken);
        return Ok(new { updated = messages.Count, status = request.Status });
    }

    [HttpPut("{messageId:guid}")]
    public async Task<IActionResult> EditMessage(Guid messageId, [FromBody] EditMessageRequest request, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();
        var message = await dbContext.ChatMessages.FirstOrDefaultAsync(x => x.Id == messageId, cancellationToken);
        if (message is null) return NotFound("Message not found.");

        if (message.SenderUserId != currentUserId)
            return Forbid("You can only edit your own messages.");

        message.Message = request.NewMessage.Trim();
        message.IsEdited = true;
        message.EditedAt = DateTimeOffset.UtcNow;

        await dbContext.SaveChangesAsync(cancellationToken);
        return Ok(MapToResponse(message));
    }

    [HttpDelete("{messageId:guid}")]
    public async Task<IActionResult> DeleteMessage(Guid messageId, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();
        var message = await dbContext.ChatMessages.FirstOrDefaultAsync(x => x.Id == messageId, cancellationToken);
        if (message is null) return NotFound("Message not found.");

        if (message.SenderUserId != currentUserId)
            return Forbid("You can only delete your own messages.");

        message.IsDeleted = true;
        message.Message = "This message was deleted";
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new { deleted = true, messageId });
    }

    private static ChatMessageExtendedResponse MapToResponse(ChatMessage message) =>
        new(
            message.Id,
            message.SenderUserId,
            message.RecipientUserId,
            message.GroupId,
            message.Message,
            message.MessageType,
            message.MediaUrl,
            message.ClientMessageId,
            message.DeliveryStatus,
            message.DeliveredAt,
            message.ReadAt,
            message.ReplyToMessageId,
            message.IsEdited,
            message.EditedAt,
            message.IsDeleted,
            message.VoiceDurationSeconds,
            message.FileName,
            message.FileSize,
            message.SourceLanguage,
            message.TargetLanguage,
            message.TranslatedMessage,
            message.CreatedAt
        );

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

// Backward-compatible record definitions
public record SendMessageRequest(Guid RecipientUserId, string? Message, string? MessageType = "Text", string? MediaUrl = null);
public record ChatMessageResponse(Guid Id, Guid SenderUserId, Guid RecipientUserId, string Message, string MessageType, string? MediaUrl, string? SourceLanguage, string? TargetLanguage, string? TranslatedMessage, DateTimeOffset CreatedAt);
