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
        return Ok(new AuthResponse(user.Id, user.DisplayName, user.Email, tokenService.CreateToken(user), user.Username, user.PreferredSourceLanguage, user.PreferredTargetLanguage));
    }

    [HttpPost("login")]
    public async Task<ActionResult<AuthResponse>> Login(LoginRequest request, CancellationToken cancellationToken)
    {
        var identifier = !string.IsNullOrWhiteSpace(request.Username) 
            ? request.Username.Trim() 
            : (request.Email?.Trim() ?? string.Empty);
        if (string.IsNullOrWhiteSpace(identifier) || string.IsNullOrWhiteSpace(request.Password))
            return BadRequest("Email/Username and password are required.");

        var normalizedIdentifier = usernameValidator.Normalize(identifier);
        var lowerIdentifier = identifier.ToLowerInvariant();

        var user = await dbContext.Users.FirstOrDefaultAsync(x =>
            x.Email == lowerIdentifier ||
            (x.NormalizedUsername != null && x.NormalizedUsername == normalizedIdentifier),
            cancellationToken);

        if (user is null || !passwordHasher.Verify(request.Password, user.PasswordHash))
            return Unauthorized("Invalid email/username or password.");

        if (user.IsDeactivated)
            return Unauthorized("This account has been deactivated.");

        user.LastLoginAt = DateTimeOffset.UtcNow;
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new AuthResponse(user.Id, user.DisplayName, user.Email, tokenService.CreateToken(user), user.Username, user.PreferredSourceLanguage, user.PreferredTargetLanguage));
    }
}
