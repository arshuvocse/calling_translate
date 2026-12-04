namespace VoiceTranslator.Domain.Entities;

public sealed class DealTransaction
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid DealId { get; set; }
    public Guid UserId { get; set; }
    public string Title { get; set; } = string.Empty;
    public decimal Amount { get; set; }
    public string Currency { get; set; } = "BDT";
    public string Type { get; set; } = "escrow_lock"; // deposit, escrow_lock, payment_released, refund
    public string Status { get; set; } = "Completed";
    public string? ReferenceId { get; set; }
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public SecureDeal? Deal { get; set; }
    public AppUser? User { get; set; }
}
