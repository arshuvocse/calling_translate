namespace VoiceTranslator.Domain.Entities;

public sealed class ContentHashtag
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid HashtagId { get; set; }
    public string ContentType { get; set; } = "Post"; // Post, Video, Short, Live
    public Guid ContentId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public Hashtag? Hashtag { get; set; }
}
