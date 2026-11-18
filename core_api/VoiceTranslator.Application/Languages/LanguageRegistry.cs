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
            SttLanguageCode: "ar-SA",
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

        // Additional Asian, Middle Eastern, European & Americas Dialects
        RegisterSimple("en-AU", "English (Australia)", "English (AU)", "🇦🇺", "en-AU", "en", "en-AU", "en-AU-Neural2-A", ["australian"]);
        RegisterSimple("en-IN", "English (India)", "English (IN)", "🇮🇳", "en-IN", "en", "en-IN", "en-IN-Neural2-A", []);
        RegisterSimple("en-CA", "English (Canada)", "English (CA)", "🇨🇦", "en-CA", "en", "en-US", "en-US-Neural2-F", []);
        RegisterSimple("fr-CA", "French (Canada)", "Français (CA)", "🇨🇦", "fr-CA", "fr", "fr-CA", "fr-CA-Neural2-A", []);
        RegisterSimple("es-MX", "Spanish (Mexico)", "Español (MX)", "🇲🇽", "es-MX", "es", "es-US", "es-US-Neural2-A", []);
        RegisterSimple("ar-AE", "Arabic (UAE)", "العربية (الإمارات)", "🇦🇪", "ar-AE", "ar", "ar-XA", "ar-XA-Wavenet-A", []);
        RegisterSimple("ar-KW", "Arabic (Kuwait)", "العربية (الكويت)", "🇰🇼", "ar-KW", "ar", "ar-XA", "ar-XA-Wavenet-A", []);
        RegisterSimple("ar-QA", "Arabic (Qatar)", "العربية (قطر)", "🇶🇦", "ar-QA", "ar", "ar-XA", "ar-XA-Wavenet-A", []);
        RegisterSimple("ur-PK", "Urdu (Pakistan)", "اردو", "🇵🇰", "ur-PK", "ur", "ur-IN", "ur-IN-Wavenet-A", ["ur", "ur-IN", "urdu"]);
        RegisterSimple("ne-NP", "Nepali", "नेपाली", "🇳🇵", "ne-NP", "ne", "ne-NP", "", ["ne", "nepali"]);
        RegisterSimple("si-LK", "Sinhala", "සිංහල", "🇱🇰", "si-LK", "si", "si-LK", "", ["si", "sinhala"]);
        RegisterSimple("ta-IN", "Tamil", "தமிழ்", "🇮🇳", "ta-IN", "ta", "ta-IN", "ta-IN-Wavenet-A", ["ta", "ta-LK", "ta-SG", "tamil"]);
        RegisterSimple("te-IN", "Telugu", "తెలుగు", "🇮🇳", "te-IN", "te", "te-IN", "te-IN-Standard-A", ["te", "telugu"]);
        RegisterSimple("mr-IN", "Marathi", "मराठी", "🇮🇳", "mr-IN", "mr", "mr-IN", "mr-IN-Wavenet-A", ["mr", "marathi"]);
        RegisterSimple("gu-IN", "Gujarati", "ગુજરાતી", "🇮🇳", "gu-IN", "gu", "gu-IN", "gu-IN-Wavenet-A", ["gu", "gujarati"]);
        RegisterSimple("kn-IN", "Kannada", "ಕನ್ನಡ", "🇮🇳", "kn-IN", "kn", "kn-IN", "kn-IN-Wavenet-A", ["kn", "kannada"]);
        RegisterSimple("ml-IN", "Malayalam", "മലയാളം", "🇮🇳", "ml-IN", "ml", "ml-IN", "ml-IN-Wavenet-A", ["ml", "malayalam"]);
        RegisterSimple("pa-IN", "Punjabi", "ਪੰਜਾਬੀ", "🇮🇳", "pa-Guru-IN", "pa", "pa-IN", "pa-IN-Wavenet-A", ["pa", "punjabi"]);
        RegisterSimple("zh-CN", "Chinese (Simplified)", "中文 (简体)", "🇨🇳", "cmn-Hans-CN", "zh-CN", "cmn-CN", "cmn-CN-Wavenet-A", ["zh", "zh-Hans", "chinese", "mandarin"]);
        RegisterSimple("zh-TW", "Chinese (Traditional)", "中文 (繁體)", "🇹🇼", "cmn-Hant-TW", "zh-TW", "cmn-TW", "cmn-TW-Wavenet-A", ["zh-Hant"]);
        RegisterSimple("yue-HK", "Cantonese (Hong Kong)", "粵語", "🇭🇰", "yue-Hant-HK", "zh-TW", "yue-HK", "yue-HK-Standard-A", ["zh-HK", "yue", "cantonese"]);
        RegisterSimple("ko-KR", "Korean", "한국어", "🇰🇷", "ko-KR", "ko", "ko-KR", "ko-KR-Neural2-A", ["ko", "korean"]);
        RegisterSimple("it-IT", "Italian", "Italiano", "🇮🇹", "it-IT", "it", "it-IT", "it-IT-Neural2-A", ["it", "italian"]);
        RegisterSimple("pt-BR", "Portuguese (Brazil)", "Português (BR)", "🇧🇷", "pt-BR", "pt", "pt-BR", "pt-BR-Neural2-A", ["pt", "portuguese"]);
        RegisterSimple("pt-PT", "Portuguese (Portugal)", "Português (PT)", "🇵🇹", "pt-PT", "pt", "pt-PT", "pt-PT-Wavenet-A", []);
        RegisterSimple("ru-RU", "Russian", "Русский", "🇷🇺", "ru-RU", "ru", "ru-RU", "ru-RU-Wavenet-A", ["ru", "russian"]);
        RegisterSimple("tr-TR", "Turkish", "Türkçe", "🇹🇷", "tr-TR", "tr", "tr-TR", "tr-TR-Wavenet-A", ["tr", "turkish"]);
        RegisterSimple("nl-NL", "Dutch", "Nederlands", "🇳🇱", "nl-NL", "nl", "nl-NL", "nl-NL-Wavenet-A", ["nl", "dutch"]);
        RegisterSimple("sv-SE", "Swedish", "Svenska", "🇸🇪", "sv-SE", "sv", "sv-SE", "sv-SE-Wavenet-A", ["sv", "swedish"]);
        RegisterSimple("nb-NO", "Norwegian", "Norsk", "🇳🇴", "nb-NO", "no", "nb-NO", "nb-NO-Wavenet-A", ["no", "no-NO", "norwegian"]);
        RegisterSimple("da-DK", "Danish", "Dansk", "🇩🇰", "da-DK", "da", "da-DK", "da-DK-Wavenet-A", ["da", "danish"]);
        RegisterSimple("fi-FI", "Finnish", "Suomi", "🇫🇮", "fi-FI", "fi", "fi-FI", "fi-FI-Wavenet-A", ["fi", "finnish"]);
        RegisterSimple("pl-PL", "Polish", "Polski", "🇵🇱", "pl-PL", "pl", "pl-PL", "pl-PL-Wavenet-A", ["pl", "polish"]);
        RegisterSimple("uk-UA", "Ukrainian", "Українська", "🇺🇦", "uk-UA", "uk", "uk-UA", "uk-UA-Wavenet-A", ["uk", "ukrainian"]);
        RegisterSimple("el-GR", "Greek", "Ελληνικά", "🇬🇷", "el-GR", "el", "el-GR", "el-GR-Wavenet-A", ["el", "greek"]);
        RegisterSimple("cs-CZ", "Czech", "Čeština", "🇨🇿", "cs-CZ", "cs", "cs-CZ", "cs-CZ-Wavenet-A", ["cs", "czech"]);
        RegisterSimple("ro-RO", "Romanian", "Română", "🇷🇴", "ro-RO", "ro", "ro-RO", "ro-RO-Wavenet-A", ["ro", "romanian"]);
        RegisterSimple("hu-HU", "Hungarian", "Magyar", "🇭🇺", "hu-HU", "hu", "hu-HU", "hu-HU-Wavenet-A", ["hu", "hungarian"]);
        RegisterSimple("id-ID", "Indonesian", "Bahasa Indonesia", "🇮🇩", "id-ID", "id", "id-ID", "id-ID-Wavenet-A", ["id", "indonesian"]);
        RegisterSimple("ms-MY", "Malay", "Bahasa Melayu", "🇲🇾", "ms-MY", "ms", "ms-MY", "ms-MY-Wavenet-A", ["ms", "malay"]);
        RegisterSimple("th-TH", "Thai", "ไทย", "🇹🇭", "th-TH", "th", "th-TH", "th-TH-Standard-A", ["th", "thai"]);
        RegisterSimple("vi-VN", "Vietnamese", "Tiếng Việt", "🇻🇳", "vi-VN", "vi", "vi-VN", "vi-VN-Wavenet-A", ["vi", "vietnamese"]);
        RegisterSimple("fil-PH", "Filipino", "Filipino", "🇵🇭", "fil-PH", "tl", "fil-PH", "fil-PH-Wavenet-A", ["tl", "tl-PH", "filipino", "tagalog"]);
        RegisterSimple("he-IL", "Hebrew", "עברית", "🇮🇱", "he-IL", "he", "he-IL", "he-IL-Wavenet-A", ["he", "iw", "hebrew"]);
        RegisterSimple("fa-IR", "Persian", "فارسی", "🇮🇷", "fa-IR", "fa", "fa-IR", "", ["fa", "fa-AF", "persian", "farsi"]);
        RegisterSimple("sw-KE", "Swahili", "Kiswahili", "🇰🇪", "sw-KE", "sw", "sw-KE", "", ["sw", "sw-TZ", "swahili"]);
        RegisterSimple("af-ZA", "Afrikaans", "Afrikaans", "🇿🇦", "af-ZA", "af", "af-ZA", "af-ZA-Standard-A", ["af", "afrikaans"]);
        RegisterSimple("my-MM", "Burmese", "မြန်မာဘာသာ", "🇲🇲", "my-MM", "my", "my-MM", "", ["my", "burmese"]);
        RegisterSimple("km-KH", "Khmer", "ខ្មែរ", "🇰🇭", "km-KH", "km", "km-KH", "", ["km", "khmer"]);
        RegisterSimple("lo-LA", "Lao", "ລາວ", "🇱🇦", "lo-LA", "lo", "lo-LA", "", ["lo", "lao"]);
    }

    private static void RegisterSimple(
        string code,
        string displayName,
        string nativeName,
        string flag,
        string sttCode,
        string translationCode,
        string ttsCode,
        string voiceName,
        string[] alts)
    {
        Register(new LanguageInfo(
            Code: code,
            DisplayName: displayName,
            NativeName: nativeName,
            FlagEmoji: flag,
            SttLanguageCode: sttCode,
            TranslationCode: translationCode,
            TtsLanguageCode: ttsCode,
            TtsDefaultVoiceName: voiceName,
            TtsSsmlGender: "FEMALE",
            AlternativeCodes: alts));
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

        // Fallback or generic Google cloud language mapping (avoid inventing invalid regional codes/voices like ur-UR-Standard-A)
        var tagLower = primaryTag.ToLowerInvariant();
        var langRegion = normalized.Contains('-') ? normalized : tagLower;
        return new LanguageInfo(
            Code: normalized,
            DisplayName: normalized,
            NativeName: normalized,
            FlagEmoji: "🌐",
            SttLanguageCode: langRegion,
            TranslationCode: tagLower,
            TtsLanguageCode: langRegion,
            TtsDefaultVoiceName: string.Empty,
            TtsSsmlGender: "FEMALE");
    }

    public static IReadOnlyList<LanguageInfo> GetAllSupportedLanguages()
    {
        return Registry.Values.DistinctBy(x => x.Code).ToList();
    }
}
