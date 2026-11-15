namespace VoiceTranslator.Domain.Entities;

public sealed class MutedUser
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public Guid MutedUserId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public AppUser? User { get; set; }
    public AppUser? MutedAppUser { get; set; }
}
