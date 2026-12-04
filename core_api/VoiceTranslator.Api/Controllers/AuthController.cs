using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public sealed class AuthController(
    IApplicationDbContext dbContext,
    IPasswordHasher passwordHasher,
    ITokenService tokenService,
    IUsernameValidator usernameValidator) : ControllerBase
{
    [HttpPost("register")]
    public async Task<ActionResult<AuthResponse>> Register(RegisterRequest request, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(request.Email) || string.IsNullOrWhiteSpace(request.Password) || request.Password.Length < 6)
            return BadRequest("Valid email and password with at least 6 characters are required.");

        var email = request.Email.Trim().ToLowerInvariant();
        if (await dbContext.Users.AnyAsync(x => x.Email == email, cancellationToken))
            return Conflict("Email already registered.");

        var rawPhone = !string.IsNullOrWhiteSpace(request.PhoneNumber) ? request.PhoneNumber : request.Phone;
        var normalizedPhone = NormalizePhone(rawPhone);
        if (!string.IsNullOrWhiteSpace(rawPhone) && normalizedPhone == null)
            return BadRequest("Valid phone number digits are required.");
        if (normalizedPhone != null && normalizedPhone.Length > 32)
            return BadRequest("Phone number must be 32 characters or fewer.");
        if (normalizedPhone != null && await dbContext.Users.AnyAsync(x => x.PhoneNumber == normalizedPhone, cancellationToken))
            return Conflict("Phone number already registered.");

        string? assignedUsername = null;
        string? normalizedUsername = null;

        if (!string.IsNullOrWhiteSpace(request.Username))
        {
            var (isValid, errorReason) = usernameValidator.Validate(request.Username);
            if (!isValid)
                return BadRequest(errorReason);

            normalizedUsername = usernameValidator.Normalize(request.Username);
            if (await dbContext.Users.AnyAsync(x => x.NormalizedUsername == normalizedUsername, cancellationToken))
                return Conflict("Username is already taken.");

            assignedUsername = "@" + normalizedUsername;
        }
        else
        {
            // Auto-generate candidate handle from display name
            var baseCandidate = usernameValidator.Normalize(request.DisplayName);
            if (!string.IsNullOrEmpty(baseCandidate) && baseCandidate.Length >= 3 && !usernameValidator.IsReserved(baseCandidate))
            {
                var candidate = baseCandidate;
                if (!await dbContext.Users.AnyAsync(x => x.NormalizedUsername == candidate, cancellationToken))
                {
                    normalizedUsername = candidate;
                    assignedUsername = "@" + candidate;
                }
            }
        }

        var user = new AppUser
        {
            DisplayName = request.DisplayName.Trim(),
            Email = email,
            PhoneNumber = normalizedPhone,
            PasswordHash = passwordHasher.Hash(request.Password),
            PreferredSourceLanguage = request.SourceLanguage,
            PreferredTargetLanguage = request.TargetLanguage,
            Username = assignedUsername,
            NormalizedUsername = normalizedUsername,
            UsernameChangedAt = normalizedUsername != null ? DateTimeOffset.UtcNow : null,
            LastLoginAt = DateTimeOffset.UtcNow
        };

        dbContext.Users.Add(user);
        await dbContext.SaveChangesAsync(cancellationToken);

        if (normalizedPhone != null)
        {
            var pendingMessages = await dbContext.ChatMessages
                .Where(m => m.RecipientUserId == null && m.RecipientPhone == normalizedPhone)
                .ToListAsync(cancellationToken);

            if (pendingMessages.Count > 0)
            {
                foreach (var msg in pendingMessages)
                {
                    msg.RecipientUserId = user.Id;
                }

                await dbContext.SaveChangesAsync(cancellationToken);
            }
        }

        return Ok(BuildAuthResponse(user));
    }

    [HttpPost("login")]
    public async Task<ActionResult<AuthResponse>> Login(LoginRequest request, CancellationToken cancellationToken)
    {
        var identifier = !string.IsNullOrWhiteSpace(request.Username)
            ? request.Username.Trim()
            : (request.Email?.Trim() ?? string.Empty);
        if (string.IsNullOrWhiteSpace(identifier) || string.IsNullOrWhiteSpace(request.Password))
            return BadRequest("Email/Username/Phone and password are required.");

        var normalizedIdentifier = usernameValidator.Normalize(identifier);
        var lowerIdentifier = identifier.ToLowerInvariant();
        var normalizedPhone = !identifier.Contains('@') && !identifier.Any(char.IsLetter)
            ? NormalizePhone(identifier)
            : null;
        var phoneTail = normalizedPhone != null
            ? normalizedPhone.TrimStart('+').TrimStart('0')
            : string.Empty;

        var user = await dbContext.Users.FirstOrDefaultAsync(x =>
            x.Email == lowerIdentifier ||
            (x.NormalizedUsername != null && x.NormalizedUsername == normalizedIdentifier) ||
            (normalizedPhone != null && x.PhoneNumber != null &&
                (x.PhoneNumber == normalizedPhone ||
                 (phoneTail.Length >= 6 && x.PhoneNumber.EndsWith(phoneTail)))),
            cancellationToken);

        if (user is null || !passwordHasher.Verify(request.Password, user.PasswordHash))
            return Unauthorized("Invalid email/username or password.");

        if (user.IsDeactivated)
            return Unauthorized("This account has been deactivated.");

        user.LastLoginAt = DateTimeOffset.UtcNow;
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(BuildAuthResponse(user));
    }

    private AuthResponse BuildAuthResponse(AppUser user) => new(
        user.Id,
        user.DisplayName,
        user.Email,
        tokenService.CreateToken(user),
        user.Username,
        user.PreferredSourceLanguage,
        user.PreferredTargetLanguage,
        user.PhoneNumber,
        user.IsVerified,
        user.AvatarUrl,
        user.Role
    );

    private static string? NormalizePhone(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        var trimmed = raw.Trim();
        var hasPlus = trimmed.StartsWith('+');
        var digits = new string(trimmed.Where(char.IsDigit).ToArray());
        if (string.IsNullOrEmpty(digits)) return null;
        return hasPlus ? "+" + digits : digits;
    }
}
