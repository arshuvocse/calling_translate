import 'global_countries_data.dart';

class SupportedLanguage {
  final String code;
  final String displayName;
  final String nativeName;
  final String flagEmoji;
  final String googleSttCode;
  final String googleTtsVoice;

  const SupportedLanguage({
    required this.code,
    required this.displayName,
    required this.nativeName,
    required this.flagEmoji,
    required this.googleSttCode,
    required this.googleTtsVoice,
  });

  String get menuLabel => '$flagEmoji $displayName ($nativeName)';
}

class LanguageConfig {
  static const List<SupportedLanguage> _curatedLanguages = [
    // Asia & Middle East
    SupportedLanguage(code: 'bn-BD', displayName: 'Bangla (Bangladesh)', nativeName: 'বাংলা', flagEmoji: '🇧🇩', googleSttCode: 'bn-BD', googleTtsVoice: 'bn-IN-Wavenet-A'),
    SupportedLanguage(code: 'hi-IN', displayName: 'Hindi (India)', nativeName: 'हिन्दी', flagEmoji: '🇮🇳', googleSttCode: 'hi-IN', googleTtsVoice: 'hi-IN-Neural2-A'),
    SupportedLanguage(code: 'ur-PK', displayName: 'Urdu (Pakistan)', nativeName: 'اردو', flagEmoji: '🇵🇰', googleSttCode: 'ur-PK', googleTtsVoice: 'ur-PK-Wavenet-A'),
    SupportedLanguage(code: 'ne-NP', displayName: 'Nepali (Nepal)', nativeName: 'नेपाली', flagEmoji: '🇳🇵', googleSttCode: 'ne-NP', googleTtsVoice: 'ne-NP-Standard-A'),
    SupportedLanguage(code: 'si-LK', displayName: 'Sinhala (Sri Lanka)', nativeName: 'සිංහල', flagEmoji: '🇱🇰', googleSttCode: 'si-LK', googleTtsVoice: 'si-LK-Standard-A'),
    SupportedLanguage(code: 'dz-BT', displayName: 'Dzongkha (Bhutan)', nativeName: 'རྫོང་ཁ', flagEmoji: '🇧🇹', googleSttCode: 'dz-BT', googleTtsVoice: 'dz-BT-Standard-A'),
    SupportedLanguage(code: 'dv-MV', displayName: 'Dhivehi (Maldives)', nativeName: 'ދިވެހި', flagEmoji: '🇲🇻', googleSttCode: 'dv-MV', googleTtsVoice: 'dv-MV-Standard-A'),
    SupportedLanguage(code: 'ar-SA', displayName: 'Arabic (Saudi Arabia)', nativeName: 'العربية', flagEmoji: '🇸🇦', googleSttCode: 'ar-XA', googleTtsVoice: 'ar-XA-Wavenet-A'),
    SupportedLanguage(code: 'ar-AE', displayName: 'Arabic (UAE)', nativeName: 'العربية (الإمارات)', flagEmoji: '🇦🇪', googleSttCode: 'ar-AE', googleTtsVoice: 'ar-XA-Wavenet-B'),
    SupportedLanguage(code: 'ar-QA', displayName: 'Arabic (Qatar)', nativeName: 'العربية (قطر)', flagEmoji: '🇶🇦', googleSttCode: 'ar-QA', googleTtsVoice: 'ar-XA-Wavenet-A'),
    SupportedLanguage(code: 'ar-KW', displayName: 'Arabic (Kuwait)', nativeName: 'العربية (الكويت)', flagEmoji: '🇰🇼', googleSttCode: 'ar-KW', googleTtsVoice: 'ar-XA-Wavenet-C'),
    SupportedLanguage(code: 'ar-OM', displayName: 'Arabic (Oman)', nativeName: 'العربية (عمان)', flagEmoji: '🇴🇲', googleSttCode: 'ar-OM', googleTtsVoice: 'ar-XA-Wavenet-A'),
    SupportedLanguage(code: 'ar-BH', displayName: 'Arabic (Bahrain)', nativeName: 'العربية (البحرين)', flagEmoji: '🇧🇭', googleSttCode: 'ar-BH', googleTtsVoice: 'ar-XA-Wavenet-B'),
    SupportedLanguage(code: 'ar-EG', displayName: 'Arabic (Egypt)', nativeName: 'العربية (مصر)', flagEmoji: '🇪🇬', googleSttCode: 'ar-EG', googleTtsVoice: 'ar-XA-Wavenet-D'),
    SupportedLanguage(code: 'ar-JO', displayName: 'Arabic (Jordan)', nativeName: 'العربية (الأردن)', flagEmoji: '🇯🇴', googleSttCode: 'ar-JO', googleTtsVoice: 'ar-XA-Wavenet-A'),
    SupportedLanguage(code: 'ar-LB', displayName: 'Arabic (Lebanon)', nativeName: 'العربية (لبنان)', flagEmoji: '🇱🇧', googleSttCode: 'ar-LB', googleTtsVoice: 'ar-XA-Wavenet-B'),
    SupportedLanguage(code: 'ar-IQ', displayName: 'Arabic (Iraq)', nativeName: 'العربية (العراق)', flagEmoji: '🇮🇶', googleSttCode: 'ar-IQ', googleTtsVoice: 'ar-XA-Wavenet-C'),
    SupportedLanguage(code: 'fa-IR', displayName: 'Persian (Iran)', nativeName: 'فارسی', flagEmoji: '🇮🇷', googleSttCode: 'fa-IR', googleTtsVoice: 'fa-IR-Standard-A'),
    SupportedLanguage(code: 'he-IL', displayName: 'Hebrew (Israel)', nativeName: 'עברית', flagEmoji: '🇮🇱', googleSttCode: 'he-IL', googleTtsVoice: 'he-IL-Wavenet-A'),
    SupportedLanguage(code: 'tr-TR', displayName: 'Turkish (Turkey)', nativeName: 'Türkçe', flagEmoji: '🇹🇷', googleSttCode: 'tr-TR', googleTtsVoice: 'tr-TR-Wavenet-A'),
    SupportedLanguage(code: 'ja-JP', displayName: 'Japanese (Japan)', nativeName: '日本語', flagEmoji: '🇯🇵', googleSttCode: 'ja-JP', googleTtsVoice: 'ja-JP-Neural2-B'),
    SupportedLanguage(code: 'zh-CN', displayName: 'Chinese (Mandarin)', nativeName: '中文', flagEmoji: '🇨🇳', googleSttCode: 'cmn-Hans-CN', googleTtsVoice: 'cmn-CN-Wavenet-A'),
    SupportedLanguage(code: 'ko-KR', displayName: 'Korean (South Korea)', nativeName: '한국어', flagEmoji: '🇰🇷', googleSttCode: 'ko-KR', googleTtsVoice: 'ko-KR-Wavenet-A'),
    SupportedLanguage(code: 'id-ID', displayName: 'Indonesian (Indonesia)', nativeName: 'Bahasa Indonesia', flagEmoji: '🇮🇩', googleSttCode: 'id-ID', googleTtsVoice: 'id-ID-Wavenet-A'),
    SupportedLanguage(code: 'ms-MY', displayName: 'Malay (Malaysia)', nativeName: 'Bahasa Melayu', flagEmoji: '🇲🇾', googleSttCode: 'ms-MY', googleTtsVoice: 'ms-MY-Wavenet-A'),
    SupportedLanguage(code: 'en-SG', displayName: 'English (Singapore)', nativeName: 'English (Singapore)', flagEmoji: '🇸🇬', googleSttCode: 'en-SG', googleTtsVoice: 'en-SG-Neural2-A'),
    SupportedLanguage(code: 'th-TH', displayName: 'Thai (Thailand)', nativeName: 'ไทย', flagEmoji: '🇹🇭', googleSttCode: 'th-TH', googleTtsVoice: 'th-TH-Neural2-C'),
    SupportedLanguage(code: 'vi-VN', displayName: 'Vietnamese (Vietnam)', nativeName: 'Tiếng Việt', flagEmoji: '🇻🇳', googleSttCode: 'vi-VN', googleTtsVoice: 'vi-VN-Wavenet-A'),
    SupportedLanguage(code: 'fil-PH', displayName: 'Filipino (Philippines)', nativeName: 'Filipino', flagEmoji: '🇵🇭', googleSttCode: 'fil-PH', googleTtsVoice: 'fil-PH-Wavenet-A'),
    SupportedLanguage(code: 'ta-IN', displayName: 'Tamil (India/SG)', nativeName: 'தமிழ்', flagEmoji: '🇮🇳', googleSttCode: 'ta-IN', googleTtsVoice: 'ta-IN-Wavenet-A'),

    // Americas
    SupportedLanguage(code: 'en-US', displayName: 'English (United States)', nativeName: 'English (US)', flagEmoji: '🇺🇸', googleSttCode: 'en-US', googleTtsVoice: 'en-US-Neural2-F'),
    SupportedLanguage(code: 'en-CA', displayName: 'English (Canada)', nativeName: 'English (Canada)', flagEmoji: '🇨🇦', googleSttCode: 'en-CA', googleTtsVoice: 'en-CA-Neural2-A'),
    SupportedLanguage(code: 'fr-CA', displayName: 'French (Canada)', nativeName: 'Français (Canada)', flagEmoji: '🇨🇦', googleSttCode: 'fr-CA', googleTtsVoice: 'fr-CA-Neural2-A'),
    SupportedLanguage(code: 'es-MX', displayName: 'Spanish (Mexico)', nativeName: 'Español (México)', flagEmoji: '🇲🇽', googleSttCode: 'es-MX', googleTtsVoice: 'es-MX-Neural2-A'),
    SupportedLanguage(code: 'pt-BR', displayName: 'Portuguese (Brazil)', nativeName: 'Português (Brasil)', flagEmoji: '🇧🇷', googleSttCode: 'pt-BR', googleTtsVoice: 'pt-BR-Neural2-A'),
    SupportedLanguage(code: 'es-AR', displayName: 'Spanish (Argentina)', nativeName: 'Español (Argentina)', flagEmoji: '🇦🇷', googleSttCode: 'es-AR', googleTtsVoice: 'es-US-Neural2-A'),
    SupportedLanguage(code: 'es-CO', displayName: 'Spanish (Colombia)', nativeName: 'Español (Colombia)', flagEmoji: '🇨🇴', googleSttCode: 'es-CO', googleTtsVoice: 'es-US-Neural2-B'),
    SupportedLanguage(code: 'es-CL', displayName: 'Spanish (Chile)', nativeName: 'Español (Chile)', flagEmoji: '🇨🇱', googleSttCode: 'es-CL', googleTtsVoice: 'es-US-Neural2-C'),
    SupportedLanguage(code: 'es-PE', displayName: 'Spanish (Peru)', nativeName: 'Español (Perú)', flagEmoji: '🇵🇪', googleSttCode: 'es-PE', googleTtsVoice: 'es-US-Neural2-A'),
    SupportedLanguage(code: 'es-VE', displayName: 'Spanish (Venezuela)', nativeName: 'Español (Venezuela)', flagEmoji: '🇻🇪', googleSttCode: 'es-VE', googleTtsVoice: 'es-US-Neural2-B'),

    // Europe
    SupportedLanguage(code: 'en-GB', displayName: 'English (United Kingdom)', nativeName: 'English (UK)', flagEmoji: '🇬🇧', googleSttCode: 'en-GB', googleTtsVoice: 'en-GB-Neural2-B'),
    SupportedLanguage(code: 'de-DE', displayName: 'German (Germany)', nativeName: 'Deutsch', flagEmoji: '🇩🇪', googleSttCode: 'de-DE', googleTtsVoice: 'de-DE-Neural2-A'),
    SupportedLanguage(code: 'fr-FR', displayName: 'French (France)', nativeName: 'Français', flagEmoji: '🇫🇷', googleSttCode: 'fr-FR', googleTtsVoice: 'fr-FR-Neural2-A'),
    SupportedLanguage(code: 'es-ES', displayName: 'Spanish (Spain)', nativeName: 'Español (España)', flagEmoji: '🇪🇸', googleSttCode: 'es-ES', googleTtsVoice: 'es-ES-Neural2-A'),
    SupportedLanguage(code: 'it-IT', displayName: 'Italian (Italy)', nativeName: 'Italiano', flagEmoji: '🇮🇹', googleSttCode: 'it-IT', googleTtsVoice: 'it-IT-Neural2-A'),
    SupportedLanguage(code: 'pt-PT', displayName: 'Portuguese (Portugal)', nativeName: 'Português (Portugal)', flagEmoji: '🇵🇹', googleSttCode: 'pt-PT', googleTtsVoice: 'pt-PT-Wavenet-A'),
    SupportedLanguage(code: 'ru-RU', displayName: 'Russian (Russia)', nativeName: 'Русский', flagEmoji: '🇷🇺', googleSttCode: 'ru-RU', googleTtsVoice: 'ru-RU-Wavenet-A'),
    SupportedLanguage(code: 'nl-NL', displayName: 'Dutch (Netherlands)', nativeName: 'Nederlands', flagEmoji: '🇳🇱', googleSttCode: 'nl-NL', googleTtsVoice: 'nl-NL-Wavenet-A'),
    SupportedLanguage(code: 'sv-SE', displayName: 'Swedish (Sweden)', nativeName: 'Svenska', flagEmoji: '🇸🇪', googleSttCode: 'sv-SE', googleTtsVoice: 'sv-SE-Wavenet-A'),
    SupportedLanguage(code: 'no-NO', displayName: 'Norwegian (Norway)', nativeName: 'Norsk', flagEmoji: '🇳🇴', googleSttCode: 'nb-NO', googleTtsVoice: 'nb-NO-Wavenet-A'),
    SupportedLanguage(code: 'da-DK', displayName: 'Danish (Denmark)', nativeName: 'Dansk', flagEmoji: '🇩🇰', googleSttCode: 'da-DK', googleTtsVoice: 'da-DK-Wavenet-A'),
    SupportedLanguage(code: 'fi-FI', displayName: 'Finnish (Finland)', nativeName: 'Suomi', flagEmoji: '🇫🇮', googleSttCode: 'fi-FI', googleTtsVoice: 'fi-FI-Wavenet-A'),
    SupportedLanguage(code: 'pl-PL', displayName: 'Polish (Poland)', nativeName: 'Polski', flagEmoji: '🇵🇱', googleSttCode: 'pl-PL', googleTtsVoice: 'pl-PL-Wavenet-A'),
    SupportedLanguage(code: 'ro-RO', displayName: 'Romanian (Romania)', nativeName: 'Română', flagEmoji: '🇷🇴', googleSttCode: 'ro-RO', googleTtsVoice: 'ro-RO-Wavenet-A'),
    SupportedLanguage(code: 'cs-CZ', displayName: 'Czech (Czech Republic)', nativeName: 'Čeština', flagEmoji: '🇨🇿', googleSttCode: 'cs-CZ', googleTtsVoice: 'cs-CZ-Wavenet-A'),
    SupportedLanguage(code: 'hu-HU', displayName: 'Hungarian (Hungary)', nativeName: 'Magyar', flagEmoji: '🇭🇺', googleSttCode: 'hu-HU', googleTtsVoice: 'hu-HU-Wavenet-A'),
    SupportedLanguage(code: 'el-GR', displayName: 'Greek (Greece)', nativeName: 'Ελληνικά', flagEmoji: '🇬🇷', googleSttCode: 'el-GR', googleTtsVoice: 'el-GR-Wavenet-A'),
    SupportedLanguage(code: 'uk-UA', displayName: 'Ukrainian (Ukraine)', nativeName: 'Українська', flagEmoji: '🇺🇦', googleSttCode: 'uk-UA', googleTtsVoice: 'uk-UA-Wavenet-A'),
    SupportedLanguage(code: 'en-IE', displayName: 'English (Ireland)', nativeName: 'Gaeilge / English', flagEmoji: '🇮🇪', googleSttCode: 'en-IE', googleTtsVoice: 'en-GB-Neural2-A'),
    SupportedLanguage(code: 'de-AT', displayName: 'German (Austria)', nativeName: 'Deutsch (Österreich)', flagEmoji: '🇦🇹', googleSttCode: 'de-AT', googleTtsVoice: 'de-DE-Neural2-B'),
    SupportedLanguage(code: 'de-CH', displayName: 'German (Switzerland)', nativeName: 'Deutsch (Schweiz)', flagEmoji: '🇨🇭', googleSttCode: 'de-CH', googleTtsVoice: 'de-DE-Neural2-C'),

    // Oceania
    SupportedLanguage(code: 'en-AU', displayName: 'English (Australia)', nativeName: 'English (Australia)', flagEmoji: '🇦🇺', googleSttCode: 'en-AU', googleTtsVoice: 'en-AU-Neural2-A'),
    SupportedLanguage(code: 'en-NZ', displayName: 'English (New Zealand)', nativeName: 'English (NZ)', flagEmoji: '🇳🇿', googleSttCode: 'en-NZ', googleTtsVoice: 'en-AU-Neural2-B'),

    // Africa
    SupportedLanguage(code: 'en-ZA', displayName: 'English (South Africa)', nativeName: 'English (South Africa)', flagEmoji: '🇿🇦', googleSttCode: 'en-ZA', googleTtsVoice: 'en-ZA-Wavenet-A'),
    SupportedLanguage(code: 'en-NG', displayName: 'English (Nigeria)', nativeName: 'Nigerian English / Pidgin', flagEmoji: '🇳🇬', googleSttCode: 'en-NG', googleTtsVoice: 'en-NG-Wavenet-A'),
    SupportedLanguage(code: 'en-GH', displayName: 'English (Ghana)', nativeName: 'English (Ghana)', flagEmoji: '🇬🇭', googleSttCode: 'en-GH', googleTtsVoice: 'en-GH-Wavenet-A'),
    SupportedLanguage(code: 'am-ET', displayName: 'Amharic (Ethiopia)', nativeName: 'አማርኛ', flagEmoji: '🇪🇹', googleSttCode: 'am-ET', googleTtsVoice: 'am-ET-Standard-A'),
    SupportedLanguage(code: 'sw-KE', displayName: 'Swahili (Kenya/East Africa)', nativeName: 'Kiswahili', flagEmoji: '🇰🇪', googleSttCode: 'sw-KE', googleTtsVoice: 'sw-KE-Wavenet-A'),
    SupportedLanguage(code: 'ar-MA', displayName: 'Arabic (Morocco)', nativeName: 'العربية (المغرب)', flagEmoji: '🇲🇦', googleSttCode: 'ar-MA', googleTtsVoice: 'ar-XA-Wavenet-A'),
    SupportedLanguage(code: 'ar-DZ', displayName: 'Arabic (Algeria)', nativeName: 'العربية (الجزائر)', flagEmoji: '🇩🇿', googleSttCode: 'ar-DZ', googleTtsVoice: 'ar-XA-Wavenet-B'),
    SupportedLanguage(code: 'ar-TN', displayName: 'Arabic (Tunisia)', nativeName: 'العربية (تونس)', flagEmoji: '🇹🇳', googleSttCode: 'ar-TN', googleTtsVoice: 'ar-XA-Wavenet-A'),
    SupportedLanguage(code: 'ar-LY', displayName: 'Arabic (Libya)', nativeName: 'العربية (ليبيا)', flagEmoji: '🇱🇾', googleSttCode: 'ar-LY', googleTtsVoice: 'ar-XA-Wavenet-C'),
    SupportedLanguage(code: 'ar-SD', displayName: 'Arabic (Sudan)', nativeName: 'العربية (السودان)', flagEmoji: '🇸🇩', googleSttCode: 'ar-SD', googleTtsVoice: 'ar-XA-Wavenet-A'),
    SupportedLanguage(code: 'so-SO', displayName: 'Somali (Somalia)', nativeName: 'Soomaaliga', flagEmoji: '🇸🇴', googleSttCode: 'so-SO', googleTtsVoice: 'en-ZA-Wavenet-A'),
    SupportedLanguage(code: 'sw-TZ', displayName: 'Swahili (Tanzania)', nativeName: 'Kiswahili (Tanzania)', flagEmoji: '🇹🇿', googleSttCode: 'sw-TZ', googleTtsVoice: 'sw-KE-Wavenet-A'),
    SupportedLanguage(code: 'sw-UG', displayName: 'Swahili (Uganda)', nativeName: 'Kiswahili (Uganda)', flagEmoji: '🇺🇬', googleSttCode: 'sw-UG', googleTtsVoice: 'sw-KE-Wavenet-A'),
    SupportedLanguage(code: 'rw-RW', displayName: 'Kinyarwanda (Rwanda)', nativeName: 'Ikinyarwanda', flagEmoji: '🇷🇼', googleSttCode: 'rw-RW', googleTtsVoice: 'en-ZA-Wavenet-A'),
    SupportedLanguage(code: 'fr-SN', displayName: 'French (Senegal)', nativeName: 'Français (Sénégal)', flagEmoji: '🇸🇳', googleSttCode: 'fr-SN', googleTtsVoice: 'fr-FR-Neural2-A'),
    SupportedLanguage(code: 'fr-CI', displayName: 'French (Ivory Coast)', nativeName: 'Français (Côte d\'Ivoire)', flagEmoji: '🇨🇮', googleSttCode: 'fr-CI', googleTtsVoice: 'fr-FR-Neural2-B'),
    SupportedLanguage(code: 'fr-CM', displayName: 'French (Cameroon)', nativeName: 'Français (Cameroun)', flagEmoji: '🇨🇲', googleSttCode: 'fr-CM', googleTtsVoice: 'fr-FR-Neural2-A'),
    SupportedLanguage(code: 'en-ZW', displayName: 'English (Zimbabwe)', nativeName: 'English (Zimbabwe)', flagEmoji: '🇿🇼', googleSttCode: 'en-ZW', googleTtsVoice: 'en-ZA-Wavenet-A'),
    SupportedLanguage(code: 'en-ZM', displayName: 'English (Zambia)', nativeName: 'English (Zambia)', flagEmoji: '🇿🇲', googleSttCode: 'en-ZM', googleTtsVoice: 'en-ZA-Wavenet-A'),
    SupportedLanguage(code: 'en-MU', displayName: 'English (Mauritius)', nativeName: 'Morisyen / English', flagEmoji: '🇲🇺', googleSttCode: 'en-MU', googleTtsVoice: 'en-GB-Neural2-A'),

    // More Asia & Central Asia
    SupportedLanguage(code: 'my-MM', displayName: 'Burmese (Myanmar)', nativeName: 'မြန်မာစာ', flagEmoji: '🇲🇲', googleSttCode: 'my-MM', googleTtsVoice: 'my-MM-Standard-A'),
    SupportedLanguage(code: 'km-KH', displayName: 'Khmer (Cambodia)', nativeName: 'ភាសាខ្មែរ', flagEmoji: '🇰🇭', googleSttCode: 'km-KH', googleTtsVoice: 'km-KH-Standard-A'),
    SupportedLanguage(code: 'lo-LA', displayName: 'Lao (Laos)', nativeName: 'ພາສາລາວ', flagEmoji: '🇱🇦', googleSttCode: 'lo-LA', googleTtsVoice: 'lo-LA-Standard-A'),
    SupportedLanguage(code: 'ms-BN', displayName: 'Malay (Brunei)', nativeName: 'Bahasa Melayu (Brunei)', flagEmoji: '🇧🇳', googleSttCode: 'ms-BN', googleTtsVoice: 'ms-MY-Wavenet-A'),
    SupportedLanguage(code: 'zh-TW', displayName: 'Chinese (Taiwan Traditional)', nativeName: '繁體中文 (台灣)', flagEmoji: '🇹🇼', googleSttCode: 'cmn-Hant-TW', googleTtsVoice: 'cmn-TW-Wavenet-A'),
    SupportedLanguage(code: 'yue-HK', displayName: 'Cantonese (Hong Kong)', nativeName: '廣東話 (香港)', flagEmoji: '🇭🇰', googleSttCode: 'yue-Hant-HK', googleTtsVoice: 'yue-HK-Standard-A'),
    SupportedLanguage(code: 'zh-MO', displayName: 'Chinese (Macau)', nativeName: '中文 (澳門)', flagEmoji: '🇲🇴', googleSttCode: 'cmn-Hant-MO', googleTtsVoice: 'cmn-TW-Wavenet-B'),
    SupportedLanguage(code: 'mn-MN', displayName: 'Mongolian (Mongolia)', nativeName: 'Монгол хэл', flagEmoji: '🇲🇳', googleSttCode: 'mn-MN', googleTtsVoice: 'mn-MN-Standard-A'),
    SupportedLanguage(code: 'kk-KZ', displayName: 'Kazakh (Kazakhstan)', nativeName: 'Қазақ тілі', flagEmoji: '🇰🇿', googleSttCode: 'kk-KZ', googleTtsVoice: 'ru-RU-Wavenet-A'),
    SupportedLanguage(code: 'uz-UZ', displayName: 'Uzbek (Uzbekistan)', nativeName: 'Oʻzbekcha', flagEmoji: '🇺🇿', googleSttCode: 'uz-UZ', googleTtsVoice: 'ru-RU-Wavenet-A'),
    SupportedLanguage(code: 'az-AZ', displayName: 'Azerbaijani (Azerbaijan)', nativeName: 'Azərbaycan dili', flagEmoji: '🇦🇿', googleSttCode: 'az-AZ', googleTtsVoice: 'tr-TR-Wavenet-A'),
    SupportedLanguage(code: 'ka-GE', displayName: 'Georgian (Georgia)', nativeName: 'ქართული', flagEmoji: '🇬🇪', googleSttCode: 'ka-GE', googleTtsVoice: 'ka-GE-Standard-A'),
    SupportedLanguage(code: 'hy-AM', displayName: 'Armenian (Armenia)', nativeName: 'Հայերեն', flagEmoji: '🇦🇲', googleSttCode: 'hy-AM', googleTtsVoice: 'hy-AM-Standard-A'),

    // More Europe
    SupportedLanguage(code: 'nl-BE', displayName: 'Dutch (Belgium)', nativeName: 'Nederlands (België)', flagEmoji: '🇧🇪', googleSttCode: 'nl-BE', googleTtsVoice: 'nl-BE-Wavenet-A'),
    SupportedLanguage(code: 'fr-BE', displayName: 'French (Belgium)', nativeName: 'Français (Belgique)', flagEmoji: '🇧🇪', googleSttCode: 'fr-BE', googleTtsVoice: 'fr-FR-Neural2-A'),
    SupportedLanguage(code: 'sk-SK', displayName: 'Slovak (Slovakia)', nativeName: 'Slovenčina', flagEmoji: '🇸🇰', googleSttCode: 'sk-SK', googleTtsVoice: 'sk-SK-Wavenet-A'),
    SupportedLanguage(code: 'bg-BG', displayName: 'Bulgarian (Bulgaria)', nativeName: 'Български', flagEmoji: '🇧🇬', googleSttCode: 'bg-BG', googleTtsVoice: 'bg-BG-Standard-A'),
    SupportedLanguage(code: 'hr-HR', displayName: 'Croatian (Croatia)', nativeName: 'Hrvatski', flagEmoji: '🇭🇷', googleSttCode: 'hr-HR', googleTtsVoice: 'hr-HR-Wavenet-A'),
    SupportedLanguage(code: 'sr-RS', displayName: 'Serbian (Serbia)', nativeName: 'Српски', flagEmoji: '🇷🇸', googleSttCode: 'sr-RS', googleTtsVoice: 'sr-RS-Standard-A'),
    SupportedLanguage(code: 'sl-SI', displayName: 'Slovenian (Slovenia)', nativeName: 'Slovenščina', flagEmoji: '🇸🇮', googleSttCode: 'sl-SI', googleTtsVoice: 'sl-SI-Standard-A'),
    SupportedLanguage(code: 'lt-LT', displayName: 'Lithuanian (Lithuania)', nativeName: 'Lietuvių', flagEmoji: '🇱🇹', googleSttCode: 'lt-LT', googleTtsVoice: 'lt-LT-Standard-A'),
    SupportedLanguage(code: 'lv-LV', displayName: 'Latvian (Latvia)', nativeName: 'Latviešu', flagEmoji: '🇱🇻', googleSttCode: 'lv-LV', googleTtsVoice: 'lv-LV-Standard-A'),
    SupportedLanguage(code: 'et-EE', displayName: 'Estonian (Estonia)', nativeName: 'Eesti keel', flagEmoji: '🇪🇪', googleSttCode: 'et-EE', googleTtsVoice: 'et-EE-Standard-A'),
    SupportedLanguage(code: 'is-IS', displayName: 'Icelandic (Iceland)', nativeName: 'Íslenska', flagEmoji: '🇮🇸', googleSttCode: 'is-IS', googleTtsVoice: 'is-IS-Standard-A'),
    SupportedLanguage(code: 'mt-MT', displayName: 'Maltese (Malta)', nativeName: 'Malti', flagEmoji: '🇲🇹', googleSttCode: 'mt-MT', googleTtsVoice: 'it-IT-Neural2-A'),
    SupportedLanguage(code: 'lb-LU', displayName: 'Luxembourgish (Luxembourg)', nativeName: 'Lëtzebuergesch', flagEmoji: '🇱🇺', googleSttCode: 'de-LU', googleTtsVoice: 'de-DE-Neural2-A'),

    // More Americas & Caribbean
    SupportedLanguage(code: 'es-EC', displayName: 'Spanish (Ecuador)', nativeName: 'Español (Ecuador)', flagEmoji: '🇪🇨', googleSttCode: 'es-EC', googleTtsVoice: 'es-US-Neural2-A'),
    SupportedLanguage(code: 'es-BO', displayName: 'Spanish (Bolivia)', nativeName: 'Español (Bolivia)', flagEmoji: '🇧🇴', googleSttCode: 'es-BO', googleTtsVoice: 'es-US-Neural2-B'),
    SupportedLanguage(code: 'es-PY', displayName: 'Spanish (Paraguay)', nativeName: 'Español (Paraguay)', flagEmoji: '🇵🇾', googleSttCode: 'es-PY', googleTtsVoice: 'es-US-Neural2-A'),
    SupportedLanguage(code: 'es-UY', displayName: 'Spanish (Uruguay)', nativeName: 'Español (Uruguay)', flagEmoji: '🇺🇾', googleSttCode: 'es-UY', googleTtsVoice: 'es-US-Neural2-B'),
    SupportedLanguage(code: 'es-CR', displayName: 'Spanish (Costa Rica)', nativeName: 'Español (Costa Rica)', flagEmoji: '🇨🇷', googleSttCode: 'es-CR', googleTtsVoice: 'es-US-Neural2-C'),
    SupportedLanguage(code: 'es-PA', displayName: 'Spanish (Panama)', nativeName: 'Español (Panamá)', flagEmoji: '🇵🇦', googleSttCode: 'es-PA', googleTtsVoice: 'es-US-Neural2-A'),
    SupportedLanguage(code: 'es-DO', displayName: 'Spanish (Dominican Rep)', nativeName: 'Español (Rep. Dominicana)', flagEmoji: '🇩🇴', googleSttCode: 'es-DO', googleTtsVoice: 'es-US-Neural2-B'),
    SupportedLanguage(code: 'en-JM', displayName: 'English (Jamaica)', nativeName: 'Patois / Jamaican English', flagEmoji: '🇯🇲', googleSttCode: 'en-JM', googleTtsVoice: 'en-US-Neural2-F'),
    SupportedLanguage(code: 'en-TT', displayName: 'English (Trinidad & Tobago)', nativeName: 'English (Trinidad)', flagEmoji: '🇹🇹', googleSttCode: 'en-TT', googleTtsVoice: 'en-US-Neural2-A'),

    // Pacific / Oceania
    SupportedLanguage(code: 'en-FJ', displayName: 'English (Fiji)', nativeName: 'Na Vosa Vakaviti / English', flagEmoji: '🇫🇯', googleSttCode: 'en-FJ', googleTtsVoice: 'en-AU-Neural2-A'),
  ];

  static final List<SupportedLanguage> languages = _buildAllCountryLanguages();

  static List<SupportedLanguage> _buildAllCountryLanguages() {
    final result = List<SupportedLanguage>.from(_curatedLanguages);
    final seenCodes = result.map((l) => l.code.toLowerCase()).toSet();
    final prefixVoices = <String, String>{};
    final prefixNames = <String, String>{};
    for (final lang in _curatedLanguages) {
      final prefix = lang.code.split(RegExp(r'[-_]')).first.toLowerCase();
      prefixVoices.putIfAbsent(prefix, () => lang.googleTtsVoice);
      prefixNames.putIfAbsent(prefix, () => lang.displayName.split('(').first.trim());
    }

    for (final country in GlobalCountriesData.allCountries) {
      final code = country.defaultLanguageCode.trim();
      if (code.isEmpty || !seenCodes.add(code.toLowerCase())) continue;
      final prefix = code.split(RegExp(r'[-_]')).first.toLowerCase();
      final baseLangName = prefixNames[prefix] ?? prefix.toUpperCase();
      result.add(
        SupportedLanguage(
          code: code,
          displayName: '${country.name} (${country.code})',
          nativeName: '$baseLangName • ${country.region} • ${country.dialCode}',
          flagEmoji: country.flag,
          googleSttCode: code,
          googleTtsVoice: prefixVoices[prefix] ?? '$code-Standard-A',
        ),
      );
    }
    return List<SupportedLanguage>.unmodifiable(result);
  }

  static SupportedLanguage resolve(String? code, {String defaultCode = 'en-US'}) {
    if (code == null || code.trim().isEmpty) {
      return languages.firstWhere((l) => l.code == defaultCode, orElse: () => languages[0]);
    }

    final trimmed = code.trim();
    // Direct match
    for (final lang in languages) {
      if (lang.code.toLowerCase() == trimmed.toLowerCase()) return lang;
    }

    // Preferred canonical defaults for bare 2-letter language codes
    const preferredDefaults = <String, String>{
      'en': 'en-US',
      'bn': 'bn-BD',
      'ar': 'ar-SA',
      'es': 'es-ES',
      'fr': 'fr-FR',
      'de': 'de-DE',
      'pt': 'pt-BR',
      'zh': 'zh-CN',
    };
    final prefix = trimmed.split(RegExp(r'[-_]'))[0].toLowerCase();
    final preferredCode = preferredDefaults[prefix];
    if (preferredCode != null) {
      for (final lang in languages) {
        if (lang.code.toLowerCase() == preferredCode.toLowerCase()) return lang;
      }
    }

    // Prefix match (e.g., 'bn' -> 'bn-BD', 'en' -> 'en-US')
    for (final lang in languages) {
      if (lang.code.toLowerCase().startsWith(prefix)) return lang;
    }

    // Fallback
    return SupportedLanguage(
      code: trimmed,
      displayName: trimmed,
      nativeName: trimmed,
      flagEmoji: '🌐',
      googleSttCode: trimmed,
      googleTtsVoice: '$trimmed-Standard-A',
    );
  }

  static String getDisplayName(String? code) => resolve(code).displayName;
  static String getFlag(String? code) => resolve(code).flagEmoji;
}
