namespace VoiceTranslator.Domain.Entities;

public sealed class UserFollower
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid FollowerUserId { get; set; }
    public Guid FollowingUserId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public AppUser? FollowerUser { get; set; }
    public AppUser? FollowingUser { get; set; }
}
