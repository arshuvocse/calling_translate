namespace VoiceTranslator.Domain.Entities;

public sealed class BlockedUser
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public Guid BlockedUserId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public AppUser? User { get; set; }
    public AppUser? BlockedAppUser { get; set; }
}
