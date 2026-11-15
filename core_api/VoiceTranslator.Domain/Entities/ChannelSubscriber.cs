namespace VoiceTranslator.Domain.Entities;

public sealed class ChannelSubscriber
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ChannelId { get; set; }
    public Guid SubscriberUserId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public string BellPreference { get; set; } = "All"; // All, Personalized, None

    public Channel? Channel { get; set; }
    public AppUser? SubscriberUser { get; set; }
}
