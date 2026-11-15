namespace VoiceTranslator.Domain.Entities;

public sealed class LiveStream
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid? ChannelId { get; set; }
    public Guid HostUserId { get; set; }
    public required string Title { get; set; }
    public string? Description { get; set; }
    public string Category { get; set; } = "General";
    public string? ThumbnailUrl { get; set; }
    public string StreamKey { get; set; } = Guid.NewGuid().ToString("N");
    public string Status { get; set; } = "Live"; // Live, Ended
    public string Visibility { get; set; } = "Public"; // Public, Followers, Friends, Unlisted
    public string SpeakingLanguage { get; set; } = "bn-BD";
    public string? TranslatedLanguagesJson { get; set; }
    public bool EnableChat { get; set; } = true;
    public bool AllowComments { get; set; } = true;
    public bool SaveReplay { get; set; } = true;
    public string? ReplayVideoUrl { get; set; }
    public int ViewersCount { get; set; } = 1;
    public int LikesCount { get; set; } = 0;
    public DateTime StartedAt { get; set; } = DateTime.UtcNow;
    public DateTime? EndedAt { get; set; }

    public Channel? Channel { get; set; }
    public AppUser? HostUser { get; set; }
}

