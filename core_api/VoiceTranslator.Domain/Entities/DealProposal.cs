namespace VoiceTranslator.Domain.Entities;

public sealed class DealProposal
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid? DealId { get; set; }
    public Guid AuthorUserId { get; set; }
    public string AuthorName { get; set; } = string.Empty;
    public string? AuthorAvatar { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Category { get; set; } = "General";
    public decimal Budget { get; set; }
    public string Currency { get; set; } = "BDT";
    public string Description { get; set; } = string.Empty;
    public int EstimatedDays { get; set; } = 7;
    public int ProposalsCount { get; set; } = 0;
    public string Status { get; set; } = "Open"; // Open, Accepted, Rejected, Closed
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public SecureDeal? Deal { get; set; }
    public AppUser? AuthorUser { get; set; }
}
