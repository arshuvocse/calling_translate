namespace VoiceTranslator.Domain.Entities;

public sealed class StoryReaction
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid StoryId { get; set; }
    public Guid UserId { get; set; }
    public string ReactionType { get; set; } = "Heart";
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public UserStory? Story { get; set; }
    public AppUser? User { get; set; }
}
