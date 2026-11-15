namespace VoiceTranslator.Domain.Entities;

public sealed class WatchHistory
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public Guid VideoId { get; set; }
    public int StartPositionSeconds { get; set; } = 0;
    public int WatchDurationSeconds { get; set; } = 0;
    public bool Completed { get; set; } = false;
    public DateTime LastWatchedAt { get; set; } = DateTime.UtcNow;

    public AppUser? User { get; set; }
    public VideoItem? Video { get; set; }
}
