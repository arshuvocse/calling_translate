namespace VoiceTranslator.Domain.Entities;

public sealed class Channel
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public required string Name { get; set; }
    public required string Handle { get; set; }
    public string? Description { get; set; }
    public string? AvatarUrl { get; set; }
    public string? CoverPhotoUrl { get; set; }
    public string Category { get; set; } = "General";
    public string? WebsiteUrl { get; set; }
    public string? SocialLinksJson { get; set; }
    public string? ContactEmail { get; set; }
    public bool IsVerified { get; set; } = false;
    public int SubscribersCount { get; set; } = 0;
    public int VideosCount { get; set; } = 0;
    public int ShortsCount { get; set; } = 0;
    public int LiveCount { get; set; } = 0;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public AppUser? User { get; set; }
}

