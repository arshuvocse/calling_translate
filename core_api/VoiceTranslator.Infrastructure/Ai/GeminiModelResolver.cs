using Microsoft.Extensions.Configuration;

namespace VoiceTranslator.Infrastructure.Ai;

/// <summary>
/// Resolves active Google Gemini Flash model candidates with automatic deprecation mapping
/// and ordered fallback when a model returns 404/429/503.
/// </summary>
internal static class GeminiModelResolver
{
    public const string DefaultAudioModel = "gemini-3-flash-preview";
    public const string DefaultTextModel = "gemini-3.1-flash-lite";

    private static readonly HashSet<string> LegacyOrDeprecatedModels = new(StringComparer.OrdinalIgnoreCase)
    {
        "gemini-2.0-flash",
        "gemini-2.5-flash",
        "gemini-2.5-flash-lite",
        "gemini-flash-lite-latest",
        "gemini-3.8-flash"
    };

    public static IReadOnlyList<string> GetCandidateModels(IConfiguration configuration, bool preferTextFast = false)
    {
        var configured = configuration["Gemini:Model"]?.Trim();
        var primaryFallback = preferTextFast ? DefaultTextModel : DefaultAudioModel;
        var secondaryFallback = preferTextFast ? DefaultAudioModel : DefaultTextModel;

        var candidates = new List<string>(3);

        if (!string.IsNullOrWhiteSpace(configured) && !LegacyOrDeprecatedModels.Contains(configured))
        {
            candidates.Add(configured);
        }

        if (!candidates.Contains(primaryFallback, StringComparer.OrdinalIgnoreCase))
        {
            candidates.Add(primaryFallback);
        }

        if (!candidates.Contains(secondaryFallback, StringComparer.OrdinalIgnoreCase))
        {
            candidates.Add(secondaryFallback);
        }

        return candidates;
    }
}
