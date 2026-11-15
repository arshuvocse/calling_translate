namespace VoiceTranslator.Domain.Entities;

public sealed class ChatGroupMember
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid GroupId { get; set; }
    public Guid UserId { get; set; }
    public string Role { get; set; } = "Member"; // Owner, Admin, Member
    public bool IsMuted { get; set; } = false;
    public DateTimeOffset JoinedAt { get; set; } = DateTimeOffset.UtcNow;

    public ChatGroup? Group { get; set; }
    public AppUser? User { get; set; }
}
