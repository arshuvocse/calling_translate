namespace VoiceTranslator.Domain.Entities;

public sealed class LiveStreamGuest
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid LiveStreamId { get; set; }
    public Guid GuestUserId { get; set; }
    public string GuestName { get; set; } = string.Empty;
    public string? GuestAvatar { get; set; }
    public string Role { get; set; } = "CoHost"; // CoHost, Guest, Speaker
    public string Status { get; set; } = "Requested"; // Requested, Approved, Rejected, Active, Left
    public bool IsMuted { get; set; } = false;
    public bool IsVideoEnabled { get; set; } = true;
    public DateTimeOffset RequestedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? JoinedAt { get; set; }
    public DateTimeOffset? LeftAt { get; set; }

    public LiveStream? LiveStream { get; set; }
    public AppUser? GuestUser { get; set; }
}
