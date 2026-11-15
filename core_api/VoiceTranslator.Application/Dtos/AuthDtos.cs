namespace VoiceTranslator.Application.Dtos;

public sealed record RegisterRequest(
    string DisplayName,
    string Email,
    string Password,
    string SourceLanguage = "bn",
    string TargetLanguage = "en",
    string? Username = null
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
    string? PreferredTargetLanguage = null
);
