namespace VoiceTranslator.Domain.Entities;

public sealed class BoostWallet
{
    public Guid UserId { get; set; }
    public decimal BalanceUsd { get; set; } = 12.50m;
    public decimal TotalDepositedUsd { get; set; } = 25.00m;
    public decimal TotalSpentUsd { get; set; } = 12.50m;
    public string Currency { get; set; } = "USD";
    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;

    public AppUser? User { get; set; }
}

