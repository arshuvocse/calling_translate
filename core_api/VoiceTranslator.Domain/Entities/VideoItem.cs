namespace VoiceTranslator.Domain.Entities;

public sealed class VideoItem
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid AuthorId { get; set; }
    public Guid? ChannelId { get; set; }
    public required string Title { get; set; }
    public string? Description { get; set; }
    public required string VideoType { get; set; } // "Quick", "Story", "Full"
    public required string Category { get; set; } // "For You", "Following", "Trending", "Education", "Music", "Tech", "Travel"
    public required string VideoUrl { get; set; }
    public required string ThumbnailUrl { get; set; }
    public required string Duration { get; set; }
    public string Privacy { get; set; } = "Public"; // Public, Followers, Friends, OnlyMe
    public string? OriginalLanguage { get; set; } = "bn";
    public string? TagsJson { get; set; }
    public string? HashtagsJson { get; set; }
    public string? CaptionsJson { get; set; }
    public string? QualityLevelsJson { get; set; } // JSON with 360p, 720p, 1080p URLs
    public string ProcessingStatus { get; set; } = "Ready"; // Uploading, Processing, Ready, Failed
    public long ViewsCount { get; set; } = 0;
    public long LikesCount { get; set; } = 0;
    public int CommentsCount { get; set; } = 0;
    public int SharesCount { get; set; } = 0;
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public AppUser? Author { get; set; }
    public Channel? Channel { get; set; }
    public ICollection<VideoComment> Comments { get; set; } = [];
}

