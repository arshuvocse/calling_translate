namespace VoiceTranslator.Domain.Entities;

public sealed class SocialPagePost
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid PageId { get; set; }
    public Guid AuthorUserId { get; set; }
    public string Content { get; set; } = string.Empty;
    public string? MediaUrl { get; set; }
    public string PostType { get; set; } = "Text"; // Text, Image, Video
    public int LikesCount { get; set; } = 0;
    public int CommentsCount { get; set; } = 0;
    public int SharesCount { get; set; } = 0;
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public SocialPage? Page { get; set; }
    public AppUser? AuthorUser { get; set; }
}
