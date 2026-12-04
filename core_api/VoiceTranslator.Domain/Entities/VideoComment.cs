namespace VoiceTranslator.Domain.Entities;

public sealed class VideoComment
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid VideoId { get; set; }
    public Guid UserId { get; set; }
    public Guid? ParentCommentId { get; set; }
    public required string CommentText { get; set; }
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public VideoItem? Video { get; set; }
    public AppUser? User { get; set; }
    public VideoComment? ParentComment { get; set; }
    public ICollection<VideoComment> Replies { get; set; } = [];
}
