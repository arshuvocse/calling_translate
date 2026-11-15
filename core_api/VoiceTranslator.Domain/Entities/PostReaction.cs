namespace VoiceTranslator.Domain.Entities;

public sealed class PostReaction
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid PostId { get; set; }
    public Guid UserId { get; set; }
    public string ReactionType { get; set; } = "Like"; // Love, Like, Haha, Wow, Sad, Angry
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public ChannelPost? Post { get; set; }
    public AppUser? User { get; set; }
}
