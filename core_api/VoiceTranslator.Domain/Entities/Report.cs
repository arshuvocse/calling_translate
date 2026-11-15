namespace VoiceTranslator.Domain.Entities;

public sealed class Report
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ReporterUserId { get; set; }
    public string TargetType { get; set; } = "Post"; // User, Channel, Post, Video, Comment, Live
    public Guid TargetId { get; set; }
    public string Reason { get; set; } = "Spam"; // Spam, Harassment, Hate, Violence, SexualContent, Copyright, Scam, FalseInformation, Other
    public string? Details { get; set; }
    public string Status { get; set; } = "Pending"; // Pending, UnderReview, Resolved, Rejected
    public string? AdminNotes { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? ResolvedAt { get; set; }

    public AppUser? ReporterUser { get; set; }
}
