namespace VoiceTranslator.Domain.Entities;

public sealed class Room
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Name { get; set; } = string.Empty;
    public string RoomType { get; set; } = "Voice"; // Voice, Video
    public string Status { get; set; } = "Active"; // Active, Closed
    public Guid CreatedByUserId { get; set; }
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    // Meeting & Host Controls
    public string? MeetingCode { get; set; }
    public bool IsScreenSharing { get; set; } = false;
    public Guid? ScreenSharerUserId { get; set; }
    public int MaxParticipants { get; set; } = 50;

    public ICollection<RoomParticipant> Participants { get; set; } = new List<RoomParticipant>();
}

