namespace VoiceTranslator.Domain.Entities;

public sealed class VideoView
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid VideoId { get; set; }
    public Guid? UserId { get; set; }
    public string? IpAddress { get; set; }
    public int WatchDurationSeconds { get; set; } = 0;
    public bool Completed { get; set; } = false;
    public DateTime ViewedAt { get; set; } = DateTime.UtcNow;

    public VideoItem? Video { get; set; }
}
