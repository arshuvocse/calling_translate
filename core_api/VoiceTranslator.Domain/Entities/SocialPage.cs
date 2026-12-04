namespace VoiceTranslator.Domain.Entities;

public sealed class SocialPage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid OwnerUserId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Handle { get; set; } = string.Empty;
    public string Category { get; set; } = "Business";
    public string? Bio { get; set; }
    public string? AvatarUrl { get; set; }
    public string? CoverPhotoUrl { get; set; }
    public string? WebsiteUrl { get; set; }
    public string? Location { get; set; }
    public bool IsVerified { get; set; } = false;
    public int FollowersCount { get; set; } = 0;
    public int LikesCount { get; set; } = 0;
    public int PostsCount { get; set; } = 0;
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public AppUser? OwnerUser { get; set; }
    public ICollection<SocialPagePost> Posts { get; set; } = [];
    public ICollection<SocialPageAdmin> Admins { get; set; } = [];
    public ICollection<SocialPageFollower> Followers { get; set; } = [];
}
