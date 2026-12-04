namespace VoiceTranslator.Domain.Entities;

public sealed class GroupPost
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid GroupId { get; set; }
    public Guid AuthorUserId { get; set; }
    public string Content { get; set; } = string.Empty;
    public string? MediaUrl { get; set; }
    public string PostType { get; set; } = "Text"; // Text, Image, Video, Poll
    public int LikesCount { get; set; } = 0;
    public int CommentsCount { get; set; } = 0;
    public bool IsPinned { get; set; } = false;
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? UpdatedAt { get; set; }

    public ChatGroup? Group { get; set; }
    public AppUser? AuthorUser { get; set; }
}
