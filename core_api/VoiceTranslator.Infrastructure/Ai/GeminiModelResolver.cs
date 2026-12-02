using Microsoft.Extensions.Configuration;

namespace VoiceTranslator.Infrastructure.Ai;

/// <summary>
/// Resolves active Google Gemini Flash model candidates with automatic deprecation mapping
/// and ordered fallback when a model returns 404/429/503.
/// </summary>
internal static class GeminiModelResolver
{
    public const string DefaultAudioModel = "gemini-2.5-flash";
    public const string DefaultTextModel = "gemini-2.5-flash-lite";
    public const string PreviewFallbackModel = "gemini-3-flash-preview";

    private static readonly HashSet<string> LegacyOrDeprecatedModels = new(StringComparer.OrdinalIgnoreCase)
    {
        "gemini-1.0-pro",
        "gemini-1.5-flash",
        "gemini-1.5-pro",
        "gemini-2.0-flash",
        "gemini-3.8-flash"
    };

    public static IReadOnlyList<string> GetCandidateModels(IConfiguration configuration, bool preferTextFast = false)
    {
        var configured = configuration["Gemini:Model"]?.Trim();
        var primaryFallback = preferTextFast ? DefaultTextModel : DefaultAudioModel;
        var secondaryFallback = preferTextFast ? DefaultAudioModel : DefaultTextModel;

        var candidates = new List<string>(4);

        if (!string.IsNullOrWhiteSpace(configured) && !LegacyOrDeprecatedModels.Contains(configured))
        {
            candidates.Add(configured);
        }

        foreach (var fallback in new[] { primaryFallback, secondaryFallback, PreviewFallbackModel })
        {
            if (!candidates.Contains(fallback, StringComparer.OrdinalIgnoreCase))
            {
                candidates.Add(fallback);
            }
        }

        return candidates;
    }
}
