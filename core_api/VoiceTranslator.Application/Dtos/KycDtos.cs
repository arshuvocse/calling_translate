namespace VoiceTranslator.Application.Dtos;

public sealed class KycStatusResponse
{
    public Guid? Id { get; set; }
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public DateTime? DateOfBirth { get; set; }
    public string Gender { get; set; } = "Male";
    public string Nationality { get; set; } = "United States";
    public string DocumentType { get; set; } = "Passport";
    public string? DocumentNumber { get; set; }
    public string? DocumentFrontUrl { get; set; }
    public string? DocumentBackUrl { get; set; }
    public string? FaceSelfieUrl { get; set; }
    public bool HasPasskey { get; set; }
    public bool PhoneVerified { get; set; }
    public bool EmailVerified { get; set; }
    public bool IsHumanVerified { get; set; }
    public string VerificationStatus { get; set; } = "Verified"; // Pending, InReview, Verified, Rejected
    public string VerificationLevel { get; set; } = "Full KYC";
    public string? RejectionReason { get; set; }
    public DateTimeOffset? ValidUntil { get; set; }
    public DateTimeOffset? SubmittedAt { get; set; }
    public DateTimeOffset? ReviewedAt { get; set; }

    public List<string> SecurityBenefits { get; set; } = new()
    {
        "Higher transaction limits",
        "Access to global P2P & escrow services",
        "More trusted verified profile badge",
        "Priority 24/7 customer support"
    };

    public List<KycHistoryItemDto> VerificationHistory { get; set; } = new();
}

public sealed class KycHistoryItemDto
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string StepName { get; set; } = string.Empty;
    public string Status { get; set; } = "Completed";
    public string? Details { get; set; }
    public DateTimeOffset CompletedAt { get; set; } = DateTimeOffset.UtcNow;
}

public sealed class SubmitKycRequest
{
    public string FullName { get; set; } = string.Empty;
    public DateTime DateOfBirth { get; set; } = new DateTime(1995, 1, 12);
    public string Gender { get; set; } = "Male"; // Male, Female, Other
    public string Nationality { get; set; } = "United States";
    public string DocumentType { get; set; } = "Passport"; // Passport, NationalID, DrivingLicense
    public string? DocumentNumber { get; set; }
    public string? DocumentFrontUrl { get; set; }
    public string? DocumentBackUrl { get; set; }
    public string? FaceSelfieUrl { get; set; }
    public bool HasPasskey { get; set; } = true;
    public bool AutoVerify { get; set; } = true;
}

public sealed class SendKycOtpRequest
{
    public string Target { get; set; } = string.Empty; // Email or phone
    public string TargetType { get; set; } = "Email"; // Email or Phone
}

public sealed class VerifyKycOtpRequest
{
    public string Target { get; set; } = string.Empty;
    public string OtpCode { get; set; } = string.Empty;
}

public sealed class ReviewKycRequest
{
    public Guid KycId { get; set; }
    public bool Approved { get; set; }
    public string? RejectionReason { get; set; }
}

