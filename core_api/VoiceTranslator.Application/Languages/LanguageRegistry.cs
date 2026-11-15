namespace VoiceTranslator.Application.Languages;

public sealed record LanguageInfo(
    string Code,
    string DisplayName,
    string NativeName,
    string FlagEmoji,
    string SttLanguageCode,
    string TranslationCode,
    string TtsLanguageCode,
    string TtsDefaultVoiceName,
    string TtsSsmlGender = "FEMALE",
    IReadOnlyList<string>? AlternativeCodes = null);

public static class LanguageRegistry
{
    private static readonly Dictionary<string, LanguageInfo> Registry = new(StringComparer.OrdinalIgnoreCase);

    static LanguageRegistry()
    {
        Register(new LanguageInfo(
            Code: "bn",
            DisplayName: "Bangla",
            NativeName: "বাংলা",
            FlagEmoji: "🇧🇩",
            SttLanguageCode: "bn-BD",
            TranslationCode: "bn",
            TtsLanguageCode: "bn-IN",
            TtsDefaultVoiceName: "bn-IN-Wavenet-A",
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: ["bn-BD", "bn-IN", "bengali"]));

        Register(new LanguageInfo(
            Code: "en-US",
            DisplayName: "English (US)",
            NativeName: "English (US)",
            FlagEmoji: "🇺🇸",
            SttLanguageCode: "en-US",
            TranslationCode: "en",
            TtsLanguageCode: "en-US",
            TtsDefaultVoiceName: "en-US-Neural2-F",
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: ["en", "english"]));

        Register(new LanguageInfo(
            Code: "en-GB",
            DisplayName: "English (UK)",
            NativeName: "English (UK)",
            FlagEmoji: "🇬🇧",
            SttLanguageCode: "en-GB",
            TranslationCode: "en",
            TtsLanguageCode: "en-GB",
            TtsDefaultVoiceName: "en-GB-Neural2-B",
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: ["en-UK", "british"]));

        Register(new LanguageInfo(
            Code: "hi",
            DisplayName: "Hindi",
            NativeName: "हिन्दी",
            FlagEmoji: "🇮🇳",
            SttLanguageCode: "hi-IN",
            TranslationCode: "hi",
            TtsLanguageCode: "hi-IN",
            TtsDefaultVoiceName: "hi-IN-Neural2-A",
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: ["hi-IN", "hindi"]));

        Register(new LanguageInfo(
            Code: "ar",
            DisplayName: "Arabic",
            NativeName: "العربية",
            FlagEmoji: "🇸🇦",
            SttLanguageCode: "ar-XA",
            TranslationCode: "ar",
            TtsLanguageCode: "ar-XA",
            TtsDefaultVoiceName: "ar-XA-Wavenet-A",
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: ["ar-SA", "ar-EG", "arabic"]));

        Register(new LanguageInfo(
            Code: "es",
            DisplayName: "Spanish",
            NativeName: "Español",
            FlagEmoji: "🇪🇸",
            SttLanguageCode: "es-ES",
            TranslationCode: "es",
            TtsLanguageCode: "es-ES",
            TtsDefaultVoiceName: "es-ES-Neural2-A",
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: ["es-ES", "es-MX", "spanish"]));

        Register(new LanguageInfo(
            Code: "fr",
            DisplayName: "French",
            NativeName: "Français",
            FlagEmoji: "🇫🇷",
            SttLanguageCode: "fr-FR",
            TranslationCode: "fr",
            TtsLanguageCode: "fr-FR",
            TtsDefaultVoiceName: "fr-FR-Neural2-A",
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: ["fr-FR", "french"]));

        Register(new LanguageInfo(
            Code: "de",
            DisplayName: "German",
            NativeName: "Deutsch",
            FlagEmoji: "🇩🇪",
            SttLanguageCode: "de-DE",
            TranslationCode: "de",
            TtsLanguageCode: "de-DE",
            TtsDefaultVoiceName: "de-DE-Neural2-A",
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: ["de-DE", "german"]));

        Register(new LanguageInfo(
            Code: "ja",
            DisplayName: "Japanese",
            NativeName: "日本語",
            FlagEmoji: "🇯🇵",
            SttLanguageCode: "ja-JP",
            TranslationCode: "ja",
            TtsLanguageCode: "ja-JP",
            TtsDefaultVoiceName: "ja-JP-Neural2-B",
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: ["ja-JP", "japanese"]));
    }

    public static void Register(LanguageInfo info)
    {
        Registry[info.Code] = info;
        if (info.AlternativeCodes != null)
        {
            foreach (var alt in info.AlternativeCodes)
            {
                Registry[alt] = info;
            }
        }
    }

    public static LanguageInfo Resolve(string? code, string defaultCode = "en-US")
    {
        if (string.IsNullOrWhiteSpace(code))
        {
            return Registry.TryGetValue(defaultCode, out var defaultInfo) ? defaultInfo : Registry["en-US"];
        }

        var normalized = code.Trim();
        if (Registry.TryGetValue(normalized, out var exact))
        {
            return exact;
        }

        // Try prefix match (e.g., 'bn-BD' -> 'bn')
        var primaryTag = normalized.Split('-', '_')[0];
        if (Registry.TryGetValue(primaryTag, out var primary))
        {
            return primary;
        }

        // Fallback or generic Google cloud language mapping
        return new LanguageInfo(
            Code: normalized,
            DisplayName: normalized,
            NativeName: normalized,
            FlagEmoji: "🌐",
            SttLanguageCode: normalized.Contains('-') ? normalized : $"{normalized}-{normalized.ToUpperInvariant()}",
            TranslationCode: primaryTag.ToLowerInvariant(),
            TtsLanguageCode: normalized.Contains('-') ? normalized : $"{normalized}-{normalized.ToUpperInvariant()}",
            TtsDefaultVoiceName: $"{normalized}-Standard-A",
            TtsSsmlGender: "FEMALE");
    }

    public static IReadOnlyList<LanguageInfo> GetAllSupportedLanguages()
    {
        return Registry.Values.DistinctBy(x => x.Code).ToList();
    }
}
