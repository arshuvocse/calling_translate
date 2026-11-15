namespace VoiceTranslator.Domain.Entities;

public sealed class FriendRequest
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid SenderUserId { get; set; }
    public Guid ReceiverUserId { get; set; }
    public string Status { get; set; } = "Pending"; // Pending, Accepted, Rejected, Cancelled, Blocked
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? RespondedAt { get; set; }

    public AppUser? SenderUser { get; set; }
    public AppUser? ReceiverUser { get; set; }
}
