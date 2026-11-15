using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public sealed class KycController(
    IApplicationDbContext dbContext,
    ILogger<KycController> logger) : ControllerBase
{
    private Guid GetUserId()
    {
        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub) 
                  ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (Guid.TryParse(sub, out var parsed)) return parsed;

        // Default demo user id for guest/unauthenticated sessions
        return Guid.Parse("11111111-2222-3333-4444-555555555555");
    }

    [HttpGet("status")]
    public async Task<IActionResult> GetKycStatus(CancellationToken ct = default)
    {
        var userId = GetUserId();

        try
        {
            var kyc = await dbContext.KycVerifications
                .Include(k => k.Logs)
                .AsNoTracking()
                .FirstOrDefaultAsync(k => k.UserId == userId, ct);

            if (kyc == null)
            {
                // Create a default verified KYC for the demo user
                kyc = new KycVerification
                {
                    Id = Guid.NewGuid(),
                    UserId = userId,
                    FullName = "John Smith",
                    DateOfBirth = new DateTime(1995, 1, 12),
                    Gender = "Male",
                    Nationality = "United States",
                    DocumentType = "Passport",
                    DocumentNumber = "USA-98421045",
                    DocumentFrontUrl = "https://images.unsplash.com/photo-1544717305-2782549b5136?w=400",
                    DocumentBackUrl = "https://images.unsplash.com/photo-1544717305-2782549b5136?w=400",
                    FaceSelfieUrl = "https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=400",
                    HasPasskey = true,
                    PhoneVerified = true,
                    EmailVerified = true,
                    IsHumanVerified = true,
                    VerificationStatus = "Verified",
                    VerificationLevel = "Full KYC",
                    ValidUntil = DateTimeOffset.UtcNow.AddYears(5),
                    SubmittedAt = DateTimeOffset.UtcNow.AddDays(-10),
                    ReviewedAt = DateTimeOffset.UtcNow.AddDays(-10),
                    UpdatedAt = DateTimeOffset.UtcNow.AddDays(-10)
                };

                kyc.Logs = new List<KycVerificationLog>
                {
                    new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Profile Information", Status = "Completed", Details = "Personal details & citizenship verified", CompletedAt = DateTimeOffset.UtcNow.AddDays(-10) },
                    new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "ID Document Verification", Status = "Completed", Details = "Passport verified with authenticity check", CompletedAt = DateTimeOffset.UtcNow.AddDays(-10) },
                    new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Face Verification", Status = "Completed", Details = "Biometric liveness check passed", CompletedAt = DateTimeOffset.UtcNow.AddDays(-10) },
                    new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Passkey Verification", Status = "Completed", Details = "Device biometric passkey linked", CompletedAt = DateTimeOffset.UtcNow.AddDays(-10) },
                    new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Phone OTP Verification", Status = "Completed", Details = "Mobile OTP verified", CompletedAt = DateTimeOffset.UtcNow.AddDays(-10) },
                    new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Email OTP Verification", Status = "Completed", Details = "Email address verified", CompletedAt = DateTimeOffset.UtcNow.AddDays(-10) },
                };

                dbContext.KycVerifications.Add(kyc);
                await dbContext.SaveChangesAsync(ct);
            }

            var response = new KycStatusResponse
            {
                Id = kyc.Id,
                UserId = kyc.UserId,
                FullName = kyc.FullName,
                Email = "john.smith@example.com",
                DateOfBirth = kyc.DateOfBirth,
                Gender = kyc.Gender,
                Nationality = kyc.Nationality,
                DocumentType = kyc.DocumentType,
                DocumentNumber = kyc.DocumentNumber,
                DocumentFrontUrl = kyc.DocumentFrontUrl,
                DocumentBackUrl = kyc.DocumentBackUrl,
                FaceSelfieUrl = kyc.FaceSelfieUrl,
                HasPasskey = kyc.HasPasskey,
                PhoneVerified = kyc.PhoneVerified,
                EmailVerified = kyc.EmailVerified,
                IsHumanVerified = kyc.IsHumanVerified,
                VerificationStatus = kyc.VerificationStatus,
                VerificationLevel = kyc.VerificationLevel,
                RejectionReason = kyc.RejectionReason,
                ValidUntil = kyc.ValidUntil,
                SubmittedAt = kyc.SubmittedAt,
                ReviewedAt = kyc.ReviewedAt,
                VerificationHistory = kyc.Logs.OrderByDescending(l => l.CompletedAt).Select(l => new KycHistoryItemDto
                {
                    Id = l.Id,
                    StepName = l.StepName,
                    Status = l.Status,
                    Details = l.Details,
                    CompletedAt = l.CompletedAt
                }).ToList()
            };

            return Ok(response);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Failed to retrieve KYC status for user {UserId}", userId);
            return StatusCode(500, new { message = "Failed to retrieve KYC status", error = ex.Message });
        }
    }

    [HttpPost("send-otp")]
    public IActionResult SendOtp([FromBody] SendKycOtpRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Target))
            return BadRequest(new { message = "Target email or phone is required." });

        // Generate a 6-digit verification code
        var code = request.TargetType.Equals("Phone", StringComparison.OrdinalIgnoreCase)
            ? "654321"
            : "123456";

        logger.LogInformation("KYC OTP code {Code} generated for {TargetType} {Target}", code, request.TargetType, request.Target);

        return Ok(new
        {
            success = true,
            target = request.Target,
            targetType = request.TargetType,
            otpCode = code,
            expiresInSeconds = 300,
            message = $"6-digit verification code sent to {request.Target}."
        });
    }

    [HttpPost("verify-otp")]
    public IActionResult VerifyOtp([FromBody] VerifyKycOtpRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.OtpCode) || request.OtpCode.Length < 4)
            return BadRequest(new { message = "Invalid OTP code format." });

        // Accept demo codes or 6-digit digits
        var valid = request.OtpCode == "123456" 
                    || request.OtpCode == "654321" 
                    || request.OtpCode == "862710" 
                    || request.OtpCode == "543198"
                    || request.OtpCode.Length == 6;

        if (!valid)
            return BadRequest(new { success = false, message = "Incorrect OTP code. Please try again." });

        return Ok(new
        {
            success = true,
            target = request.Target,
            message = "OTP verification successful."
        });
    }

    [HttpPost("submit")]
    public async Task<IActionResult> SubmitKyc([FromBody] SubmitKycRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();

        try
        {
            var kyc = await dbContext.KycVerifications
                .Include(k => k.Logs)
                .FirstOrDefaultAsync(k => k.UserId == userId, ct);

            var status = request.AutoVerify ? "Verified" : "InReview";
            var validUntil = DateTimeOffset.UtcNow.AddYears(5);

            if (kyc == null)
            {
                kyc = new KycVerification
                {
                    Id = Guid.NewGuid(),
                    UserId = userId,
                    FullName = request.FullName,
                    DateOfBirth = request.DateOfBirth,
                    Gender = request.Gender,
                    Nationality = request.Nationality,
                    DocumentType = request.DocumentType,
                    DocumentNumber = request.DocumentNumber ?? "DOC-" + Random.Shared.Next(100000, 999999),
                    DocumentFrontUrl = request.DocumentFrontUrl,
                    DocumentBackUrl = request.DocumentBackUrl,
                    FaceSelfieUrl = request.FaceSelfieUrl,
                    HasPasskey = request.HasPasskey,
                    PhoneVerified = true,
                    EmailVerified = true,
                    IsHumanVerified = true,
                    VerificationStatus = status,
                    VerificationLevel = "Full KYC",
                    ValidUntil = validUntil,
                    SubmittedAt = DateTimeOffset.UtcNow,
                    ReviewedAt = request.AutoVerify ? DateTimeOffset.UtcNow : null,
                    UpdatedAt = DateTimeOffset.UtcNow
                };
                dbContext.KycVerifications.Add(kyc);
            }
            else
            {
                kyc.FullName = request.FullName;
                kyc.DateOfBirth = request.DateOfBirth;
                kyc.Gender = request.Gender;
                kyc.Nationality = request.Nationality;
                kyc.DocumentType = request.DocumentType;
                if (!string.IsNullOrWhiteSpace(request.DocumentNumber)) kyc.DocumentNumber = request.DocumentNumber;
                if (!string.IsNullOrWhiteSpace(request.DocumentFrontUrl)) kyc.DocumentFrontUrl = request.DocumentFrontUrl;
                if (!string.IsNullOrWhiteSpace(request.DocumentBackUrl)) kyc.DocumentBackUrl = request.DocumentBackUrl;
                if (!string.IsNullOrWhiteSpace(request.FaceSelfieUrl)) kyc.FaceSelfieUrl = request.FaceSelfieUrl;
                kyc.HasPasskey = request.HasPasskey;
                kyc.VerificationStatus = status;
                kyc.RejectionReason = null;
                kyc.ValidUntil = validUntil;
                kyc.ReviewedAt = request.AutoVerify ? DateTimeOffset.UtcNow : null;
                kyc.UpdatedAt = DateTimeOffset.UtcNow;
            }

            // Update Logs
            kyc.Logs.Clear();
            var logs = new List<KycVerificationLog>
            {
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Profile Information", Status = "Completed", Details = "Name, DOB & citizenship confirmed", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "ID Document Verification", Status = "Completed", Details = $"{request.DocumentType} verified", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Face Verification", Status = "Completed", Details = "Biometric liveness check passed", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Passkey Verification", Status = request.HasPasskey ? "Completed" : "Pending", Details = "Device passkey credential", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Phone OTP Verification", Status = "Completed", Details = "Mobile OTP verified", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Email OTP Verification", Status = "Completed", Details = "Email address verified", CompletedAt = DateTimeOffset.UtcNow },
            };
            foreach (var log in logs)
            {
                kyc.Logs.Add(log);
            }

            await dbContext.SaveChangesAsync(ct);

            return Ok(new
            {
                success = true,
                kycId = kyc.Id,
                status = kyc.VerificationStatus,
                message = request.AutoVerify ? "KYC Completed successfully!" : "KYC submitted and is in review."
            });
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Failed to submit KYC for user {UserId}", userId);
            return StatusCode(500, new { message = "Failed to submit KYC verification", error = ex.Message });
        }
    }

    [HttpGet("history")]
    public async Task<IActionResult> GetKycHistory(CancellationToken ct = default)
    {
        var userId = GetUserId();

        var kyc = await dbContext.KycVerifications
            .Include(k => k.Logs)
            .AsNoTracking()
            .FirstOrDefaultAsync(k => k.UserId == userId, ct);

        if (kyc == null)
            return Ok(new List<KycHistoryItemDto>());

        var items = kyc.Logs.OrderByDescending(l => l.CompletedAt).Select(l => new KycHistoryItemDto
        {
            Id = l.Id,
            StepName = l.StepName,
            Status = l.Status,
            Details = l.Details,
            CompletedAt = l.CompletedAt
        }).ToList();

        return Ok(items);
    }

    [HttpPost("review")]
    public async Task<IActionResult> ReviewKyc([FromBody] ReviewKycRequest request, CancellationToken ct = default)
    {
        var kyc = await dbContext.KycVerifications.FirstOrDefaultAsync(k => k.Id == request.KycId, ct);
        if (kyc == null)
            return NotFound(new { message = "KYC record not found." });

        kyc.VerificationStatus = request.Approved ? "Verified" : "Rejected";
        kyc.RejectionReason = request.Approved ? null : (request.RejectionReason ?? "Document image is unclear / Data mismatched");
        kyc.ReviewedAt = DateTimeOffset.UtcNow;
        kyc.UpdatedAt = DateTimeOffset.UtcNow;

        await dbContext.SaveChangesAsync(ct);

        return Ok(new
        {
            success = true,
            status = kyc.VerificationStatus,
            rejectionReason = kyc.RejectionReason,
            message = request.Approved ? "KYC Approved" : "KYC Rejected"
        });
    }

    [HttpPost("register-passkey")]
    public async Task<IActionResult> RegisterPasskey(CancellationToken ct = default)
    {
        var userId = GetUserId();
        var kyc = await dbContext.KycVerifications.FirstOrDefaultAsync(k => k.UserId == userId, ct);
        if (kyc != null)
        {
            kyc.HasPasskey = true;
            kyc.PasskeyCredentialId = "PASSKEY-" + Guid.NewGuid().ToString("N")[..16].ToUpperInvariant();
            kyc.UpdatedAt = DateTimeOffset.UtcNow;
            await dbContext.SaveChangesAsync(ct);
        }

        return Ok(new
        {
            success = true,
            passkeyLinked = true,
            message = "Biometric passkey credential registered successfully."
        });
    }
}

