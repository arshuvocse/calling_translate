namespace VoiceTranslator.Domain.Entities;

public sealed class UsernameHistory
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string OldUsername { get; set; } = string.Empty;
    public string NewUsername { get; set; } = string.Empty;
    public DateTimeOffset ChangedAt { get; set; } = DateTimeOffset.UtcNow;
    public AppUser? User { get; set; }
}
