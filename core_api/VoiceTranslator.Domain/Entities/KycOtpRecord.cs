namespace VoiceTranslator.Domain.Entities;

public sealed class KycOtpRecord
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Target { get; set; } = string.Empty;
    public string TargetType { get; set; } = "Email"; // Email, Phone
    public string OtpCode { get; set; } = string.Empty;
    public bool IsVerified { get; set; } = false;
    public DateTimeOffset ExpiresAt { get; set; }
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
}
