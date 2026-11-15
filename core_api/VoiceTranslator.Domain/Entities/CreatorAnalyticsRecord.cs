namespace VoiceTranslator.Domain.Entities;

public sealed class CreatorAnalyticsRecord
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid? ChannelId { get; set; }
    public Guid UserId { get; set; }
    public DateTime Date { get; set; } = DateTime.UtcNow.Date;
    public long ViewsCount { get; set; } = 0;
    public long WatchTimeSeconds { get; set; } = 0;
    public int SubscribersGained { get; set; } = 0;
    public int FollowersGained { get; set; } = 0;
    public int LikesCount { get; set; } = 0;
    public int CommentsCount { get; set; } = 0;
    public int SharesCount { get; set; } = 0;
    public int LivePeakViewers { get; set; } = 0;
    public string? TopContentJson { get; set; }
}
