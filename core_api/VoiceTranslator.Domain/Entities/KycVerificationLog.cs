namespace VoiceTranslator.Domain.Entities;

public sealed class KycVerificationLog
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid KycId { get; set; }
    public string StepName { get; set; } = string.Empty;
    public string Status { get; set; } = "Completed"; // Completed, InProgress, Failed, Pending
    public string? Details { get; set; }
    public DateTimeOffset CompletedAt { get; set; } = DateTimeOffset.UtcNow;

    public KycVerification? Kyc { get; set; }
}

