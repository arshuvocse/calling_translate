namespace VoiceTranslator.Domain.Entities;

public sealed class LiveStreamChatMessage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid LiveStreamId { get; set; }
    public Guid SenderUserId { get; set; }
    public string SenderName { get; set; } = string.Empty;
    public string? SenderAvatar { get; set; }
    public string Message { get; set; } = string.Empty;
    public DateTime SentAt { get; set; } = DateTime.UtcNow;

    public LiveStream? LiveStream { get; set; }
    public AppUser? SenderUser { get; set; }
}
