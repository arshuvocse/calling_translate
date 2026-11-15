namespace VoiceTranslator.Application.Abstractions;

public interface IUsernameValidator
{
    string Normalize(string username);
    (bool IsValid, string? ErrorReason) ValidateFormat(string username);
    bool IsReserved(string normalizedUsername);
    (bool IsValid, string? ErrorReason) Validate(string username);
}
