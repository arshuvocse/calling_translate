namespace VoiceTranslator.Domain.Entities;

public sealed class SavedContent
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string ContentType { get; set; } = "Post"; // Post, QuickVideo, FullVideo, LiveReplay
    public Guid ContentId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public AppUser? User { get; set; }
}
