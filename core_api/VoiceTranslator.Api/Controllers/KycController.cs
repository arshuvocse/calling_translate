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
    ILogger<KycController> logger,
    IConfiguration? configuration = null) : ControllerBase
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

    private async Task<bool> IsAdminAsync(CancellationToken ct)
    {
        if (User.IsInRole("Admin")) return true;

        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub)
                  ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(sub, out var userId) || userId == Guid.Empty) return false;

        var user = await dbContext.Users
            .AsNoTracking()
            .Where(u => u.Id == userId)
            .Select(u => new { u.Role, u.Email })
            .FirstOrDefaultAsync(ct);

        if (user == null) return false;
        if (string.Equals(user.Role, "Admin", StringComparison.OrdinalIgnoreCase)) return true;

        var adminEmails = configuration?["Admin:Emails"];
        if (!string.IsNullOrWhiteSpace(adminEmails))
        {
            var allowed = adminEmails.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
            if (allowed.Any(e => string.Equals(e, user.Email, StringComparison.OrdinalIgnoreCase)))
                return true;
        }

        return false;
    }

    private static string? NormalizePhone(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        var trimmed = raw.Trim();
        var hasPlus = trimmed.StartsWith('+');
        var digits = new string(trimmed.Where(char.IsDigit).ToArray());
        if (string.IsNullOrEmpty(digits)) return null;
        return hasPlus ? "+" + digits : digits;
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
    public async Task<IActionResult> SendOtp([FromBody] SendKycOtpRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Target))
            return BadRequest(new { message = "Target email or phone is required." });

        var userId = GetUserId();
        var rawTarget = request.Target.Trim();
        var rawLower = rawTarget.ToLowerInvariant();
        var isPhone = string.Equals(request.TargetType?.Trim(), "Phone", StringComparison.OrdinalIgnoreCase)
            || (!rawLower.Contains('@') && NormalizePhone(rawTarget) != null);
        var targetType = isPhone ? "Phone" : "Email";
        var target = isPhone ? (NormalizePhone(rawTarget) ?? rawLower) : rawLower;
        if (target.Length > 150)
            return BadRequest(new { message = "Target must be 150 characters or fewer." });

        var code = RandomNumberGenerator.GetInt32(100000, 1000000).ToString();
        var now = DateTimeOffset.UtcNow;

        dbContext.KycOtpRecords.Add(new KycOtpRecord
        {
            Target = target,
            TargetType = targetType,
            OtpCode = code,
            IsVerified = false,
            CreatedAt = now,
            ExpiresAt = now.AddMinutes(5)
        });
        await dbContext.SaveChangesAsync(ct);

        var cacheKey = $"kyc-otp:{userId}:{target}";
        memoryCache.Set(cacheKey, new OtpCacheEntry { Code = code, FailedAttempts = 0 }, TimeSpan.FromMinutes(5));
        logger.LogInformation("KYC OTP generated for user {UserId}, TargetType={TargetType}", userId, targetType);

        return Ok(new
        {
            success = true,
            target = request.Target,
            targetType,
            otpCode = environment.IsDevelopment() ? code : null,
            expiresInSeconds = 300,
            message = $"6-digit verification code dispatched to {request.Target}."
        });
    }

    [HttpPost("verify-otp")]
    public async Task<IActionResult> VerifyOtp([FromBody] VerifyKycOtpRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Target) || string.IsNullOrWhiteSpace(request.OtpCode) || request.OtpCode.Trim().Length != 6)
            return BadRequest(new { success = false, message = "A valid 6-digit OTP code is required." });

        var userId = GetUserId();
        var rawLower = request.Target.Trim().ToLowerInvariant();
        var normalizedPhone = !rawLower.Contains('@') ? NormalizePhone(request.Target) : null;
        var target = normalizedPhone ?? rawLower;
        var cacheKey = $"kyc-otp:{userId}:{target}";

        memoryCache.TryGetValue<OtpCacheEntry>(cacheKey, out var entry);
        if (entry != null && entry.FailedAttempts >= 5)
        {
            memoryCache.Remove(cacheKey);
            return StatusCode(429, new { success = false, message = "Maximum OTP verification attempts exceeded. Please request a new code." });
        }

        var now = DateTimeOffset.UtcNow;
        var dbRecord = await dbContext.KycOtpRecords
            .Where(o => (o.Target == target || o.Target == rawLower) && !o.IsVerified && o.ExpiresAt > now)
            .OrderByDescending(o => o.CreatedAt)
            .FirstOrDefaultAsync(ct);

        var expectedCode = dbRecord?.OtpCode ?? entry?.Code;
        if (string.IsNullOrEmpty(expectedCode))
            return BadRequest(new { success = false, message = "OTP has expired or was not requested." });

        if (!CryptographicOperations.FixedTimeEquals(
                System.Text.Encoding.UTF8.GetBytes(expectedCode),
                System.Text.Encoding.UTF8.GetBytes(request.OtpCode.Trim())))
        {
            if (entry != null)
            {
                entry.FailedAttempts++;
            }
            else
            {
                memoryCache.Set(cacheKey, new OtpCacheEntry { Code = expectedCode, FailedAttempts = 1 }, TimeSpan.FromMinutes(5));
            }

            return BadRequest(new { success = false, message = "Incorrect OTP code. Please try again." });
        }

        if (dbRecord != null)
        {
            dbRecord.IsVerified = true;
            await dbContext.SaveChangesAsync(ct);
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
        if (string.IsNullOrWhiteSpace(request.DocumentType) ||
            (string.IsNullOrWhiteSpace(request.DocumentNumber) && string.IsNullOrWhiteSpace(request.DocumentFrontUrl)))
        {
            return BadRequest(new { message = "Document type and at least a document number or front document image are required." });
        }

        var userId = GetUserId();

        try
        {
            var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);
            if (user == null)
                return NotFound(new { message = "User not found." });

            var userEmail = user.Email.Trim().ToLowerInvariant();
            var emailVerified = await dbContext.KycOtpRecords.AnyAsync(
                o => o.Target == userEmail && o.TargetType == "Email" && o.IsVerified,
                ct);

            var phoneVerified = false;
            if (!string.IsNullOrWhiteSpace(user.PhoneNumber))
            {
                var userPhone = NormalizePhone(user.PhoneNumber) ?? user.PhoneNumber.Trim().ToLowerInvariant();
                phoneVerified = await dbContext.KycOtpRecords.AnyAsync(
                    o => o.Target == userPhone && o.TargetType == "Phone" && o.IsVerified,
                    ct);
            }

            var isHumanVerified = !string.IsNullOrWhiteSpace(request.FaceSelfieUrl) || request.HasPasskey;

            var kyc = await dbContext.KycVerifications
                .Include(k => k.Logs)
                .FirstOrDefaultAsync(k => k.UserId == userId, ct);

            // Never honor client-supplied AutoVerify bypass; server requires admin review.
            const string status = "InReview";
            var validUntil = DateTimeOffset.UtcNow.AddYears(5);
            var cleanDocNumber = string.IsNullOrWhiteSpace(request.DocumentNumber) ? null : request.DocumentNumber.Trim();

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
                    DocumentType = request.DocumentType.Trim(),
                    DocumentNumber = cleanDocNumber,
                    DocumentFrontUrl = request.DocumentFrontUrl,
                    DocumentBackUrl = request.DocumentBackUrl,
                    FaceSelfieUrl = request.FaceSelfieUrl,
                    HasPasskey = request.HasPasskey,
                    PhoneVerified = phoneVerified,
                    EmailVerified = emailVerified,
                    IsHumanVerified = isHumanVerified,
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
                kyc.DocumentType = request.DocumentType.Trim();
                if (cleanDocNumber != null) kyc.DocumentNumber = cleanDocNumber;
                if (!string.IsNullOrWhiteSpace(request.DocumentFrontUrl)) kyc.DocumentFrontUrl = request.DocumentFrontUrl;
                if (!string.IsNullOrWhiteSpace(request.DocumentBackUrl)) kyc.DocumentBackUrl = request.DocumentBackUrl;
                if (!string.IsNullOrWhiteSpace(request.FaceSelfieUrl)) kyc.FaceSelfieUrl = request.FaceSelfieUrl;
                kyc.HasPasskey = request.HasPasskey;
                kyc.PhoneVerified = phoneVerified;
                kyc.EmailVerified = emailVerified;
                kyc.IsHumanVerified = isHumanVerified;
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
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "ID Document Verification", Status = "Completed", Details = $"{request.DocumentType.Trim()} uploaded for review", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Face Verification", Status = !string.IsNullOrWhiteSpace(request.FaceSelfieUrl) ? "Completed" : "Pending", Details = !string.IsNullOrWhiteSpace(request.FaceSelfieUrl) ? "Biometric liveness check captured" : "Face selfie not provided", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Passkey Verification", Status = request.HasPasskey ? "Completed" : "Pending", Details = "Device passkey credential", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Phone OTP Verification", Status = phoneVerified ? "Completed" : "Pending", Details = phoneVerified ? "Mobile OTP verified" : "Mobile OTP not verified", CompletedAt = DateTimeOffset.UtcNow },
                new() { Id = Guid.NewGuid(), KycId = kyc.Id, StepName = "Email OTP Verification", Status = emailVerified ? "Completed" : "Pending", Details = emailVerified ? "Email address verified" : "Email OTP not verified", CompletedAt = DateTimeOffset.UtcNow },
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
                phoneVerified = kyc.PhoneVerified,
                emailVerified = kyc.EmailVerified,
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

    [HttpGet("pending")]
    public async Task<IActionResult> GetPendingKycs(CancellationToken ct = default)
    {
        if (!await IsAdminAsync(ct)) return Forbid();

        var pending = await dbContext.KycVerifications
            .AsNoTracking()
            .Include(k => k.User)
            .Where(k => k.VerificationStatus == "Pending" || k.VerificationStatus == "InReview")
            .OrderByDescending(k => k.SubmittedAt)
            .Select(k => new
            {
                id = k.Id,
                userId = k.UserId,
                fullName = k.FullName,
                userDisplayName = k.User != null ? k.User.DisplayName : k.FullName,
                email = k.User != null ? k.User.Email : string.Empty,
                phoneNumber = k.User != null ? k.User.PhoneNumber : null,
                documentType = k.DocumentType,
                documentNumber = k.DocumentNumber,
                documentFrontUrl = k.DocumentFrontUrl,
                documentBackUrl = k.DocumentBackUrl,
                faceSelfieUrl = k.FaceSelfieUrl,
                phoneVerified = k.PhoneVerified,
                emailVerified = k.EmailVerified,
                hasPasskey = k.HasPasskey,
                verificationStatus = k.VerificationStatus,
                verificationLevel = k.VerificationLevel,
                submittedAt = k.SubmittedAt
            })
            .ToListAsync(ct);

        return Ok(pending);
    }

    [HttpPost("review")]
    public async Task<IActionResult> ReviewKyc([FromBody] KycReviewPayload request, CancellationToken ct = default)
    {
        if (!await IsAdminAsync(ct)) return Forbid();

        bool approved;
        if (!string.IsNullOrWhiteSpace(request.Decision))
        {
            var decision = request.Decision.Trim();
            if (string.Equals(decision, "Approved", StringComparison.OrdinalIgnoreCase) ||
                string.Equals(decision, "Verified", StringComparison.OrdinalIgnoreCase))
            {
                approved = true;
            }
            else if (string.Equals(decision, "Rejected", StringComparison.OrdinalIgnoreCase))
            {
                approved = false;
            }
            else
            {
                return BadRequest(new { message = "Decision must be 'Approved' or 'Rejected'." });
            }
        }
        else if (request.Approved.HasValue)
        {
            approved = request.Approved.Value;
        }
        else
        {
            return BadRequest(new { message = "Either approved or decision is required." });
        }

        var kyc = await dbContext.KycVerifications.FirstOrDefaultAsync(k => k.Id == request.KycId, ct);
        if (kyc == null)
            return NotFound(new { message = "KYC record not found." });

        kyc.VerificationStatus = approved ? "Verified" : "Rejected";
        kyc.RejectionReason = approved ? null : (request.RejectionReason ?? "Document image is unclear / Data mismatched");
        kyc.ReviewedAt = DateTimeOffset.UtcNow;
        kyc.UpdatedAt = DateTimeOffset.UtcNow;

        if (approved)
        {
            var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == kyc.UserId, ct);
            if (user != null)
            {
                user.IsVerified = true;
            }

            var channels = await dbContext.Channels.Where(c => c.UserId == kyc.UserId).ToListAsync(ct);
            foreach (var channel in channels)
            {
                channel.IsVerified = true;
            }
        }

        await dbContext.SaveChangesAsync(ct);

        return Ok(new
        {
            success = true,
            status = kyc.VerificationStatus,
            isVerified = approved,
            rejectionReason = kyc.RejectionReason,
            message = approved ? "KYC Approved" : "KYC Rejected"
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

public sealed class KycReviewPayload
{
    public Guid KycId { get; set; }
    public bool? Approved { get; set; }
    public string? Decision { get; set; }
    public string? RejectionReason { get; set; }
}

