namespace VoiceTranslator.Domain.Entities;

public sealed class PostComment
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid PostId { get; set; }
    public Guid UserId { get; set; }
    public required string Content { get; set; }
    public int LikesCount { get; set; } = 0;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? UpdatedAt { get; set; }

    public ChannelPost? Post { get; set; }
    public AppUser? User { get; set; }
    public ICollection<CommentReply> Replies { get; set; } = [];
}
