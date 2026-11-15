namespace VoiceTranslator.Domain.Entities;

public sealed class BoostWalletTransaction
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string TransactionType { get; set; } = "AdSpend"; // TopUp, AdSpend, Refund, Withdraw
    public decimal AmountUsd { get; set; }
    public string PaymentMethod { get; set; } = "PayPal";
    public string ReferenceId { get; set; } = string.Empty;
    public string Status { get; set; } = "Completed"; // Completed, Pending, Failed
    public string Description { get; set; } = string.Empty;
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public AppUser? User { get; set; }
}

