namespace VoiceTranslator.Application.Dtos;

public record CreateBoostCampaignRequest(
    string PostId,
    string? PostTitle,
    string? PostImageUrl,
    decimal BudgetUsd,
    int DurationDays,
    string TargetLocation,
    int TargetRadiusKm,
    int TargetAgeMin,
    int TargetAgeMax,
    string TargetGender,
    string TargetLanguages,
    string? TargetInterests,
    string PaymentMethod
);

public record BoostCampaignDto(
    Guid Id,
    string PostId,
    Guid UserId,
    decimal BudgetUsd,
    int DurationDays,
    int EstimatedReachMin,
    int EstimatedReachMax,
    string TargetLocation,
    int TargetRadiusKm,
    int TargetAgeMin,
    int TargetAgeMax,
    string TargetGender,
    string TargetLanguages,
    string? TargetInterests,
    string PaymentMethod,
    string PaymentStatus,
    string CampaignStatus,
    int CurrentReach,
    int CurrentImpressions,
    int CurrentEngagement,
    int CurrentClicks,
    decimal SpentUsd,
    string? PostTitle,
    string? PostImageUrl,
    DateTimeOffset CreatedAt,
    DateTimeOffset? ApprovedAt,
    DateTimeOffset? ExpiresAt
);

public record BoostWalletDto(
    Guid UserId,
    decimal BalanceUsd,
    decimal BalanceBdt,
    decimal TotalDepositedUsd,
    decimal TotalSpentUsd,
    string Currency,
    List<BoostTransactionDto> Transactions
);

public record BoostTransactionDto(
    Guid Id,
    Guid UserId,
    string TransactionType,
    decimal AmountUsd,
    string PaymentMethod,
    string ReferenceId,
    string Status,
    string Description,
    DateTimeOffset CreatedAt
);

public record TopUpBoostWalletRequest(
    decimal AmountUsd,
    string PaymentMethod,
    string? ReferenceId
);

public record WithdrawBoostWalletRequest(
    decimal AmountUsd,
    string WithdrawalMethod,
    string AccountNumber,
    string? AccountName
);

public record BoostEstimatesDto(
    decimal BudgetUsd,
    int DurationDays,
    decimal ApproxBdt,
    int MinReach,
    int MaxReach,
    int AudienceSize,
    int RecommendedRadiusKm,
    string Note
);

public record BoostAnalyticsDto(
    Guid CampaignId,
    string PostId,
    string? PostTitle,
    string CampaignStatus,
    decimal BudgetUsd,
    decimal SpentUsd,
    int Reach,
    int Impressions,
    int Engagement,
    int Clicks,
    decimal CtrPercent,
    decimal CostPerResultUsd,
    string TargetLocation,
    int TargetRadiusKm,
    string TargetGender,
    string TargetAgeRange,
    string AlgorithmStatus,
    List<BoostDailyMetricDto> DailyTrends
);

public record BoostDailyMetricDto(
    string Date,
    int Reach,
    int Impressions,
    int Engagement,
    int Clicks
);

