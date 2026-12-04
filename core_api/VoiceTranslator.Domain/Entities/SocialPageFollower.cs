namespace VoiceTranslator.Domain.Entities;

public sealed class SocialPageFollower
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid PageId { get; set; }
    public Guid UserId { get; set; }
    public bool IsLiked { get; set; } = true;
    public DateTimeOffset FollowedAt { get; set; } = DateTimeOffset.UtcNow;

    public SocialPage? Page { get; set; }
    public AppUser? User { get; set; }
}
