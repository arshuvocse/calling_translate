namespace VoiceTranslator.Domain.Entities;

public sealed class CommentReply
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CommentId { get; set; }
    public Guid UserId { get; set; }
    public required string Content { get; set; }
    public int LikesCount { get; set; } = 0;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public PostComment? Comment { get; set; }
    public AppUser? User { get; set; }
}
