namespace VoiceTranslator.Domain.Entities;

public sealed class SecureDeal
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string DealCode { get; set; } = string.Empty;
    public Guid CreatorUserId { get; set; }
    public Guid? BuyerUserId { get; set; }
    public Guid? SellerUserId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string Category { get; set; } = "General";
    public string UserRole { get; set; } = "buyer"; // buyer, seller
    public string CounterpartyName { get; set; } = string.Empty;
    public string? CounterpartyAvatar { get; set; }
    public decimal Amount { get; set; }
    public string Currency { get; set; } = "BDT";
    public string Status { get; set; } = "created"; // created, escrowFunded, inProgress, delivered, completed, disputed, cancelled
    public DateTimeOffset Deadline { get; set; } = DateTimeOffset.UtcNow.AddDays(7);
    public string? DeliveryProofUrl { get; set; }
    public string? DeliveryNotes { get; set; }
    public string? DisputeReason { get; set; }
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? UpdatedAt { get; set; }

    public AppUser? CreatorUser { get; set; }
    public ICollection<DealTransaction> Transactions { get; set; } = [];
    public ICollection<DealProposal> Proposals { get; set; } = [];
}
