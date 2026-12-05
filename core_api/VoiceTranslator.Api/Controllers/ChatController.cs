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
            .Select(x => new ChatMessageWithPhoneResponse(
                x.Id,
                x.SenderUserId,
                x.RecipientUserId,
                x.RecipientPhone,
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

    [HttpGet("by-phone")]
    public Task<IActionResult> GetChatHistoryByPhoneQuery([FromQuery] string phone, CancellationToken cancellationToken) =>
        QueryChatHistoryByPhoneAsync(phone, cancellationToken);

    [HttpGet("by-phone/{phone}")]
    public Task<IActionResult> GetChatHistoryByPhone(string phone, CancellationToken cancellationToken) =>
        QueryChatHistoryByPhoneAsync(phone, cancellationToken);

    private async Task<IActionResult> QueryChatHistoryByPhoneAsync(string phone, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();
        var decodedPhone = Uri.UnescapeDataString(phone);
        var normalizedPhone = NormalizePhone(decodedPhone);
        if (normalizedPhone == null)
            return BadRequest("Invalid phone number.");

        var matchedUser = await dbContext.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(u => u.PhoneNumber == normalizedPhone, cancellationToken);

        var messages = await dbContext.ChatMessages
            .AsNoTracking()
            .Where(x => !x.IsDeleted &&
                        ((x.SenderUserId == currentUserId && x.RecipientPhone == normalizedPhone) ||
                         (matchedUser != null &&
                          ((x.SenderUserId == currentUserId && x.RecipientUserId == matchedUser.Id) ||
                           (x.SenderUserId == matchedUser.Id && x.RecipientUserId == currentUserId)))))
            .OrderBy(x => x.CreatedAt)
            .Select(x => new ChatMessageWithPhoneResponse(
                x.Id,
                x.SenderUserId,
                x.RecipientUserId,
                x.RecipientPhone,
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
    public async Task<IActionResult> SendMessage([FromBody] ChatSendMessageRequest request, CancellationToken cancellationToken)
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

        Guid? resolvedRecipientUserId = request.RecipientUserId.HasValue && request.RecipientUserId.Value != Guid.Empty
            ? request.RecipientUserId
            : null;
        string? resolvedRecipientPhone = null;

        if (resolvedRecipientUserId is null && !string.IsNullOrWhiteSpace(request.RecipientPhone))
        {
            var normalizedPhone = NormalizePhone(request.RecipientPhone);
            if (normalizedPhone == null)
                return BadRequest("Invalid recipient phone number.");
            if (normalizedPhone.Length > 32)
                return BadRequest("Recipient phone number must be 32 characters or fewer.");

            var matchedUser = await dbContext.Users
                .AsNoTracking()
                .FirstOrDefaultAsync(u => u.PhoneNumber == normalizedPhone, cancellationToken);

            if (matchedUser is not null)
            {
                resolvedRecipientUserId = matchedUser.Id;
            }
            else
            {
                resolvedRecipientPhone = normalizedPhone;
            }
        }

        var senderUser = await dbContext.Users.FindAsync(new object[] { senderUserId }, cancellationToken);
        var sourceLang = senderUser?.PreferredSourceLanguage ?? "en";
        var targetLang = "bn";

        if (resolvedRecipientUserId.HasValue && resolvedRecipientUserId.Value != Guid.Empty)
        {
            var recipientUser = await dbContext.Users.FindAsync(new object[] { resolvedRecipientUserId.Value }, cancellationToken);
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
            RecipientUserId = resolvedRecipientUserId,
            RecipientPhone = resolvedRecipientPhone,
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
    public async Task<ActionResult<BatchSyncResponse>> BatchSync([FromBody] ChatBatchSyncRequest request, CancellationToken cancellationToken)
    {
        if (request.Messages == null || request.Messages.Count == 0)
            return Ok(new BatchSyncResponse([], DateTimeOffset.UtcNow));

        var senderUserId = GetUserId();
        var clientIds = request.Messages.Select(m => m.ClientMessageId).Where(id => !string.IsNullOrWhiteSpace(id)).ToList();

        var existingRows = await dbContext.ChatMessages
            .Where(x => x.SenderUserId == senderUserId && x.ClientMessageId != null && clientIds.Contains(x.ClientMessageId))
            .ToListAsync(cancellationToken);
        var existingMap = existingRows
            .GroupBy(x => x.ClientMessageId!)
            .ToDictionary(g => g.Key, g => g.First());

        var normalizedPhones = request.Messages
            .Where(m => (!m.RecipientUserId.HasValue || m.RecipientUserId.Value == Guid.Empty) && !string.IsNullOrWhiteSpace(m.RecipientPhone))
            .Select(m => NormalizePhone(m.RecipientPhone))
            .Where(p => p != null && p.Length <= 32)
            .Distinct()
            .Cast<string>()
            .ToList();

        var phoneUserMap = normalizedPhones.Count > 0
            ? (await dbContext.Users
                .AsNoTracking()
                .Where(u => u.PhoneNumber != null && normalizedPhones.Contains(u.PhoneNumber))
                .Select(u => new { u.Id, PhoneNumber = u.PhoneNumber! })
                .ToListAsync(cancellationToken))
                .GroupBy(u => u.PhoneNumber)
                .ToDictionary(g => g.Key, g => g.First().Id)
            : new Dictionary<string, Guid>();

        var syncResults = new List<BatchSyncResultItem>();
        var newMessages = new List<ChatMessage>();

        foreach (var item in request.Messages)
        {
            if (existingMap.TryGetValue(item.ClientMessageId, out var existing))
            {
                syncResults.Add(new BatchSyncResultItem(item.ClientMessageId, existing.Id, "AlreadySynced", existing.CreatedAt));
                continue;
            }

            Guid? resolvedRecipientUserId = item.RecipientUserId.HasValue && item.RecipientUserId.Value != Guid.Empty
                ? item.RecipientUserId
                : null;
            string? resolvedRecipientPhone = null;

            if (resolvedRecipientUserId is null && !string.IsNullOrWhiteSpace(item.RecipientPhone))
            {
                var normalizedPhone = NormalizePhone(item.RecipientPhone);
                if (normalizedPhone != null && normalizedPhone.Length <= 32)
                {
                    if (phoneUserMap.TryGetValue(normalizedPhone, out var matchedId))
                    {
                        resolvedRecipientUserId = matchedId;
                    }
                    else
                    {
                        resolvedRecipientPhone = normalizedPhone;
                    }
                }
            }

            var msg = new ChatMessage
            {
                SenderUserId = senderUserId,
                RecipientUserId = resolvedRecipientUserId,
                RecipientPhone = resolvedRecipientPhone,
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
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "You can only edit your own messages." });

        if (string.IsNullOrWhiteSpace(request.NewMessage))
            return BadRequest("New message text is required.");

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
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "You can only delete your own messages." });

        message.IsDeleted = true;
        message.Message = "This message was deleted";
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new { deleted = true, messageId });
    }

    private static ChatMessageWithPhoneResponse MapToResponse(ChatMessage message) =>
        new(
            message.Id,
            message.SenderUserId,
            message.RecipientUserId,
            message.RecipientPhone,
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

    private static string? NormalizePhone(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        var trimmed = raw.Trim();
        var hasPlus = trimmed.StartsWith('+');
        var digits = new string(trimmed.Where(char.IsDigit).ToArray());
        if (string.IsNullOrEmpty(digits)) return null;
        return hasPlus ? "+" + digits : digits;
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

public sealed record ChatSendMessageRequest(
    Guid? RecipientUserId,
    string? Message,
    string? MessageType = "Text",
    string? MediaUrl = null,
    string? ClientMessageId = null,
    Guid? ReplyToMessageId = null,
    Guid? GroupId = null,
    int? VoiceDurationSeconds = null,
    string? FileName = null,
    long? FileSize = null,
    string? RecipientPhone = null);

public sealed record ChatBatchSyncMessageItem(
    string ClientMessageId,
    Guid? RecipientUserId,
    Guid? GroupId,
    string Message,
    string MessageType,
    string? MediaUrl,
    Guid? ReplyToMessageId,
    int? VoiceDurationSeconds,
    DateTimeOffset ClientTimestamp,
    string? RecipientPhone = null);

public sealed record ChatBatchSyncRequest(List<ChatBatchSyncMessageItem> Messages);

public sealed record ChatMessageWithPhoneResponse(
    Guid Id,
    Guid SenderUserId,
    Guid? RecipientUserId,
    string? RecipientPhone,
    Guid? GroupId,
    string Message,
    string MessageType,
    string? MediaUrl,
    string? ClientMessageId,
    string DeliveryStatus,
    DateTimeOffset? DeliveredAt,
    DateTimeOffset? ReadAt,
    Guid? ReplyToMessageId,
    bool IsEdited,
    DateTimeOffset? EditedAt,
    bool IsDeleted,
    int? VoiceDurationSeconds,
    string? FileName,
    long? FileSize,
    string? SourceLanguage,
    string? TargetLanguage,
    string? TranslatedMessage,
    DateTimeOffset CreatedAt);

// Backward-compatible record definitions
public record SendMessageRequest(Guid RecipientUserId, string? Message, string? MessageType = "Text", string? MediaUrl = null);
public record ChatMessageResponse(Guid Id, Guid SenderUserId, Guid RecipientUserId, string Message, string MessageType, string? MediaUrl, string? SourceLanguage, string? TargetLanguage, string? TranslatedMessage, DateTimeOffset CreatedAt);
