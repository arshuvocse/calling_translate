namespace VoiceTranslator.Domain.Entities;

public sealed class StoryReply
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid StoryId { get; set; }
    public Guid SenderUserId { get; set; }
    public string Message { get; set; } = string.Empty;
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public UserStory? Story { get; set; }
    public AppUser? SenderUser { get; set; }
}
