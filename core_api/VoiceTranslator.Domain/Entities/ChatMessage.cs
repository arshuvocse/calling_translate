namespace VoiceTranslator.Domain.Entities;

public sealed class ChatMessage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid SenderUserId { get; set; }
    public Guid? RecipientUserId { get; set; }
    public string? RecipientPhone { get; set; }
    public string Message { get; set; } = string.Empty;
    public string MessageType { get; set; } = "Text"; // Text, Audio, Video
    public string? MediaUrl { get; set; }
    public string? SourceLanguage { get; set; }
    public string? TargetLanguage { get; set; }
    public string? TranslatedMessage { get; set; }
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    // Offline Sync, Idempotency & Delivery Status Lifecycle
    public string? ClientMessageId { get; set; }
    public string DeliveryStatus { get; set; } = "Sent"; // Sent, Delivered, Read
    public DateTimeOffset? DeliveredAt { get; set; }
    public DateTimeOffset? ReadAt { get; set; }
    public Guid? ReplyToMessageId { get; set; }
    public bool IsEdited { get; set; } = false;
    public DateTimeOffset? EditedAt { get; set; }
    public bool IsDeleted { get; set; } = false;

    // Group Chat & Rich Media
    public Guid? GroupId { get; set; }
    public int? VoiceDurationSeconds { get; set; }
    public string? FileName { get; set; }
    public long? FileSize { get; set; }

    public AppUser? SenderUser { get; set; }
    public AppUser? RecipientUser { get; set; }
    public ChatGroup? Group { get; set; }
}

