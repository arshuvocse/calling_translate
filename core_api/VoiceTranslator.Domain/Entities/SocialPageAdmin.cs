namespace VoiceTranslator.Domain.Entities;

public sealed class SocialPageAdmin
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid PageId { get; set; }
    public Guid UserId { get; set; }
    public string Role { get; set; } = "Admin"; // Owner, Admin, Editor, Moderator
    public DateTimeOffset AssignedAt { get; set; } = DateTimeOffset.UtcNow;

    public SocialPage? Page { get; set; }
    public AppUser? User { get; set; }
}
