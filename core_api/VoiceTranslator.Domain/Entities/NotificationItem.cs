namespace VoiceTranslator.Domain.Entities;

public sealed class NotificationItem
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public Guid? ActorUserId { get; set; }
    public string Type { get; set; } = "Social"; // Follow, Subscribe, Like, Comment, Reply, Share, Live, Video, FriendRequest, Mention, System
    public string Category { get; set; } = "Social"; // All, Social, Videos, Live, System
    public required string Title { get; set; }
    public required string Body { get; set; }
    public string? TargetType { get; set; } // Post, Video, Short, Live, User, Channel
    public Guid? TargetId { get; set; }
    public string? DeepLinkUrl { get; set; }
    public bool IsRead { get; set; } = false;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public AppUser? User { get; set; }
    public AppUser? ActorUser { get; set; }
}
