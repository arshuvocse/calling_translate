namespace VoiceTranslator.Domain.Entities;

public sealed class CreatorStarGiftTransaction
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CreatorUserId { get; set; }
    public Guid? SenderUserId { get; set; }
    public string SenderName { get; set; } = "Supporter";
    /// <summary>Live | Comment | Gift</summary>
    public string SourceType { get; set; } = "Live";
    public int StarsCount { get; set; } = 0;
    public string? GiftName { get; set; }
    public string? GiftIcon { get; set; }
    public int GiftCount { get; set; } = 0;
    public decimal EstimatedUsd { get; set; } = 0m;
    public Guid? LiveStreamId { get; set; }
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public AppUser? CreatorUser { get; set; }
}
