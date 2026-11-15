namespace VoiceTranslator.Domain.Entities;

public sealed class KycVerification
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public DateTime DateOfBirth { get; set; }
    public string Gender { get; set; } = "Male";
    public string Nationality { get; set; } = "United States";
    public string DocumentType { get; set; } = "Passport"; // Passport, NationalID, DrivingLicense
    public string? DocumentNumber { get; set; }
    public string? DocumentFrontUrl { get; set; }
    public string? DocumentBackUrl { get; set; }
    public string? FaceSelfieUrl { get; set; }
    public bool HasPasskey { get; set; } = true;
    public string? PasskeyCredentialId { get; set; }
    public bool PhoneVerified { get; set; } = true;
    public bool EmailVerified { get; set; } = true;
    public bool IsHumanVerified { get; set; } = true;
    public string VerificationStatus { get; set; } = "Verified"; // Pending, InReview, Verified, Rejected
    public string VerificationLevel { get; set; } = "Full KYC";
    public string? RejectionReason { get; set; }
    public DateTimeOffset? ValidUntil { get; set; }
    public DateTimeOffset SubmittedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? ReviewedAt { get; set; }
    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;

    public AppUser? User { get; set; }
    public ICollection<KycVerificationLog> Logs { get; set; } = new List<KycVerificationLog>();
}

