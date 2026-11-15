namespace VoiceTranslator.Domain.Entities;

public sealed class Hashtag
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public required string Tag { get; set; } // e.g. "VoiceTranslator", "Bangladesh", "Tech"
    public long UsageCount { get; set; } = 1;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime LastUsedAt { get; set; } = DateTime.UtcNow;
}
