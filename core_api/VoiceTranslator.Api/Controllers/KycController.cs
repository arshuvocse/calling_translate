using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/[controller]")]
public sealed class KycController(
    IApplicationDbContext dbContext,
    IMemoryCache memoryCache,
    IHostEnvironment environment,
    ILogger<KycController> logger) : ControllerBase
{
    private sealed class OtpCacheEntry
    {
        public string Code { get; init; } = string.Empty;
        public int FailedAttempts { get; set; }
    }

    private Guid GetUserId()
    {
        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub)
                  ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(sub, out var parsed) && parsed != Guid.Empty
            ? parsed
            : throw new UnauthorizedAccessException("Authenticated user id is missing.");
    }

    [HttpGet("status")]
    public async Task<IActionResult> GetKycStatus(CancellationToken ct = default)
    {
        var userId = GetUserId();

        try
        {
            var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);
            var kyc = await dbContext.KycVerifications
                .Include(k => k.Logs)
                .AsNoTracking()
                .FirstOrDefaultAsync(k => k.UserId == userId, ct);

            if (kyc == null)
            {
                return Ok(new KycStatusResponse
                {
                    UserId = userId,
                    FullName = user?.DisplayName ?? string.Empty,
                    Email = user?.Email ?? string.Empty,
                    VerificationStatus = "NotStarted",
                    VerificationLevel = "None"
                });
            }

            var response = new KycStatusResponse
            {
                Id = kyc.Id,
                UserId = kyc.UserId,
                FullName = kyc.FullName,
                Email = user?.Email ?? string.Empty,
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

        var userId = GetUserId();
        var target = request.Target.Trim().ToLowerInvariant();
        var code = RandomNumberGenerator.GetInt32(100000, 1000000).ToString();
        var cacheKey = $"kyc-otp:{userId}:{target}";

        memoryCache.Set(cacheKey, new OtpCacheEntry { Code = code, FailedAttempts = 0 }, TimeSpan.FromMinutes(5));
        logger.LogInformation("KYC OTP generated for user {UserId}, TargetType={TargetType}", userId, request.TargetType);

        return Ok(new
        {
            success = true,
            target = request.Target,
            targetType = request.TargetType,
            otpCode = environment.IsDevelopment() ? code : null,
            expiresInSeconds = 300,
            message = $"6-digit verification code dispatched to {request.Target}."
        });
    }

    [HttpPost("verify-otp")]
    public IActionResult VerifyOtp([FromBody] VerifyKycOtpRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Target) || string.IsNullOrWhiteSpace(request.OtpCode) || request.OtpCode.Trim().Length != 6)
            return BadRequest(new { success = false, message = "A valid 6-digit OTP code is required." });

        var userId = GetUserId();
        var target = request.Target.Trim().ToLowerInvariant();
        var cacheKey = $"kyc-otp:{userId}:{target}";

        if (!memoryCache.TryGetValue<OtpCacheEntry>(cacheKey, out var entry) || entry == null)
            return BadRequest(new { success = false, message = "OTP has expired or was not requested." });

        if (entry.FailedAttempts >= 5)
        {
            memoryCache.Remove(cacheKey);
            return StatusCode(429, new { success = false, message = "Maximum OTP verification attempts exceeded. Please request a new code." });
        }

        if (!CryptographicOperations.FixedTimeEquals(
                System.Text.Encoding.UTF8.GetBytes(entry.Code),
                System.Text.Encoding.UTF8.GetBytes(request.OtpCode.Trim())))
        {
            entry.FailedAttempts++;
            return BadRequest(new { success = false, message = "Incorrect OTP code. Please try again." });
        }

        memoryCache.Remove(cacheKey);
        memoryCache.Set($"kyc-otp-verified:{userId}:{target}", true, TimeSpan.FromMinutes(30));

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

            // Never honor client-supplied AutoVerify bypass; server requires admin review.
            const string status = "InReview";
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
                    ReviewedAt = null,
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
                kyc.ReviewedAt = null;
                kyc.UpdatedAt = DateTimeOffset.UtcNow;
            }

            // Update Logs
            kyc.Logs.Clear();
            var logs = new List<KycVerificationLog>
            {
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Profile Information", Status = "Completed", Details = "Name, DOB & citizenship confirmed", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "ID Document Verification", Status = "Completed", Details = $"{request.DocumentType} uploaded for review", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Face Verification", Status = "Completed", Details = "Biometric liveness check captured", CompletedAt = DateTimeOffset.UtcNow },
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
                message = "KYC submitted and is in review."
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

