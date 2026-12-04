namespace VoiceTranslator.Domain.Entities;

public sealed class UserStory
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid AuthorId { get; set; }
    public string AuthorName { get; set; } = string.Empty;
    public string? AuthorAvatar { get; set; }
    public string MediaUrl { get; set; } = string.Empty;
    public string MediaType { get; set; } = "image"; // image or video
    public string? MusicTitle { get; set; }
    public string? MusicArtist { get; set; }
    public string? Caption { get; set; }
    public int DurationSeconds { get; set; } = 5;
    public int ViewsCount { get; set; } = 0;
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset ExpiresAt { get; set; } = DateTimeOffset.UtcNow.AddHours(24);

    public AppUser? Author { get; set; }
}

