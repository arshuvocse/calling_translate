namespace VoiceTranslator.Domain.Entities;

public sealed class BoostCampaign
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string PostId { get; set; } = string.Empty;
    public Guid UserId { get; set; }
    public decimal BudgetUsd { get; set; } = 5.00m;
    public int DurationDays { get; set; } = 5;
    public int EstimatedReachMin { get; set; } = 2000;
    public int EstimatedReachMax { get; set; } = 6000;
    public string TargetLocation { get; set; } = "Dhaka, Bangladesh";
    public int TargetRadiusKm { get; set; } = 10;
    public int TargetAgeMin { get; set; } = 18;
    public int TargetAgeMax { get; set; } = 45;
    public string TargetGender { get; set; } = "All"; // All, Men, Women
    public string TargetLanguages { get; set; } = "English, Bengali";
    public string? TargetInterests { get; set; }
    public string PaymentMethod { get; set; } = "Wallet";
    public string PaymentStatus { get; set; } = "Completed";
    public string CampaignStatus { get; set; } = "Active"; // PaymentConfirmed, UnderReview, Active, Paused, Completed
    public int CurrentReach { get; set; } = 0;
    public int CurrentImpressions { get; set; } = 0;
    public int CurrentEngagement { get; set; } = 0;
    public int CurrentClicks { get; set; } = 0;
    public decimal SpentUsd { get; set; } = 0.00m;
    public string? PostTitle { get; set; }
    public string? PostImageUrl { get; set; }
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? ApprovedAt { get; set; }
    public DateTimeOffset? ExpiresAt { get; set; }

    public AppUser? User { get; set; }
}

