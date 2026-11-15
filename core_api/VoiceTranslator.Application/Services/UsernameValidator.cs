using System.Text.RegularExpressions;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Application.Services;

public sealed partial class UsernameValidator : IUsernameValidator
{
    private static readonly HashSet<string> ReservedUsernames = new(StringComparer.OrdinalIgnoreCase)
    {
        "admin", "administrator", "root", "system", "api", "auth", "galaxy", "dale",
        "zynex", "official", "support", "help", "security", "staff", "moderator", "test",
        "null", "undefined", "login", "register", "channel", "video", "feed", "search",
        "settings", "profile", "explore", "billing", "pay", "agent", "marketplace",
        "superuser", "operator", "bot", "live", "about", "terms", "privacy", "contact"
    };

    [GeneratedRegex(@"^[a-zA-Z0-9_.]+$")]
    private static partial Regex ValidCharactersRegex();

    public string Normalize(string username)
    {
        if (string.IsNullOrWhiteSpace(username)) return string.Empty;
        var trimmed = username.Trim();
        if (trimmed.StartsWith('@'))
            trimmed = trimmed[1..];
        return trimmed.Trim().ToLowerInvariant();
    }

    public (bool IsValid, string? ErrorReason) ValidateFormat(string username)
    {
        var normalized = Normalize(username);
        if (string.IsNullOrEmpty(normalized))
            return (false, "Username cannot be empty.");

        if (normalized.Length < 3)
            return (false, "Username must be at least 3 characters long.");

        if (normalized.Length > 30)
            return (false, "Username cannot exceed 30 characters.");

        if (!ValidCharactersRegex().IsMatch(normalized))
            return (false, "Username can only contain letters, numbers, underscores, and periods.");

        if (normalized.StartsWith('.') || normalized.StartsWith('_'))
            return (false, "Username cannot start with an underscore or period.");

        if (normalized.EndsWith('.') || normalized.EndsWith('_'))
            return (false, "Username cannot end with an underscore or period.");

        if (normalized.Contains("..") || normalized.Contains("__") || normalized.Contains("._") || normalized.Contains("_."))
            return (false, "Username cannot contain consecutive symbols or mixed periods and underscores.");

        return (true, null);
    }

    public bool IsReserved(string normalizedUsername)
    {
        return ReservedUsernames.Contains(normalizedUsername);
    }

    public (bool IsValid, string? ErrorReason) Validate(string username)
    {
        var formatCheck = ValidateFormat(username);
        if (!formatCheck.IsValid)
            return formatCheck;

        var normalized = Normalize(username);
        if (IsReserved(normalized))
            return (false, $"The username '@{normalized}' is reserved and cannot be claimed.");

        return (true, null);
    }
}
