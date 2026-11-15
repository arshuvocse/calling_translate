namespace VoiceTranslator.Domain.Entities;

public sealed class RoomParticipant
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid RoomId { get; set; }
    public Guid UserId { get; set; }
    public bool IsMuted { get; set; } = false;
    public bool IsSpeaking { get; set; } = false;
    public string Role { get; set; } = "Participant"; // Host, CoHost, Participant
    public bool IsHandRaised { get; set; } = false;
    public bool IsVideoEnabled { get; set; } = true;
    public DateTimeOffset JoinedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? LeftAt { get; set; }

    public Room Room { get; set; } = null!;
    public AppUser? User { get; set; }
}

