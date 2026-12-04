namespace VoiceTranslator.Application.Dtos;

public sealed record RegisterRequest(
    string DisplayName,
    string Email,
    string Password,
    string SourceLanguage = "bn",
    string TargetLanguage = "en",
    string? Username = null,
    string? PhoneNumber = null,
    string? Phone = null
);

public sealed record LoginRequest(
    string Email,
    string Password,
    string? Username = null
);

public sealed record AuthResponse(
    Guid UserId,
    string DisplayName,
    string Email,
    string Token,
    string? Username = null,
    string? PreferredSourceLanguage = null,
    string? PreferredTargetLanguage = null,
    string? PhoneNumber = null,
    bool IsVerified = false,
    string? AvatarUrl = null,
    string Role = "User"
);
