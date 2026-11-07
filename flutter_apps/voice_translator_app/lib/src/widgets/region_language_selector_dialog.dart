import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RegionLanguageOption {
  final String code;
  final String name;
  final String flag;
  final String nativeName;

  const RegionLanguageOption({
    required this.code,
    required this.name,
    required this.flag,
    required this.nativeName,
  });
}

class RegionLanguageSelectorDialog extends StatefulWidget {
  final String currentSourceLang;
  final String currentTargetLang;
  final Function(String sourceLang, String targetLang) onSave;

  static const List<RegionLanguageOption> regions = [
    // Asia & Middle East
    RegionLanguageOption(code: 'bn-BD', name: 'Bengali (BD)', flag: '🇧🇩', nativeName: 'বাংলা (বাংলাদেশ)'),
    RegionLanguageOption(code: 'hi-IN', name: 'Hindi (IN)', flag: '🇮🇳', nativeName: 'हिन्दी (भारत)'),
    RegionLanguageOption(code: 'ur-PK', name: 'Urdu (PK)', flag: '🇵🇰', nativeName: 'اردو (پاکستان)'),
    RegionLanguageOption(code: 'ne-NP', name: 'Nepali (NP)', flag: '🇳🇵', nativeName: 'नेपाली (नेपाल)'),
    RegionLanguageOption(code: 'si-LK', name: 'Sinhala (LK)', flag: '🇱🇰', nativeName: 'සිංහල (ශ්‍රී ලංකා)'),
    RegionLanguageOption(code: 'dz-BT', name: 'Dzongkha (BT)', flag: '🇧🇹', nativeName: 'རྫོང་ཁ (འབྲུག)'),
    RegionLanguageOption(code: 'dv-MV', name: 'Dhivehi (MV)', flag: '🇲🇻', nativeName: 'ދިވެހި (ދިވެހިރާއްޖެ)'),
    RegionLanguageOption(code: 'ar-SA', name: 'Arabic (SA)', flag: '🇸🇦', nativeName: 'العربية (السعودية)'),
    RegionLanguageOption(code: 'ar-AE', name: 'Arabic (UAE)', flag: '🇦🇪', nativeName: 'العربية (الإمارات)'),
    RegionLanguageOption(code: 'ar-QA', name: 'Arabic (QA)', flag: '🇶🇦', nativeName: 'العربية (قطر)'),
    RegionLanguageOption(code: 'ar-KW', name: 'Arabic (KW)', flag: '🇰🇼', nativeName: 'العربية (الكويت)'),
    RegionLanguageOption(code: 'ar-OM', name: 'Arabic (OM)', flag: '🇴🇲', nativeName: 'العربية (عمان)'),
    RegionLanguageOption(code: 'ar-BH', name: 'Arabic (BH)', flag: '🇧🇭', nativeName: 'العربية (البحرين)'),
    RegionLanguageOption(code: 'ar-EG', name: 'Arabic (EG)', flag: '🇪🇬', nativeName: 'العربية (مصر)'),
    RegionLanguageOption(code: 'ar-JO', name: 'Arabic (JO)', flag: '🇯🇴', nativeName: 'العربية (الأردن)'),
    RegionLanguageOption(code: 'ar-LB', name: 'Arabic (LB)', flag: '🇱🇧', nativeName: 'العربية (لبنان)'),
    RegionLanguageOption(code: 'ar-IQ', name: 'Arabic (IQ)', flag: '🇮🇶', nativeName: 'العربية (العراق)'),
    RegionLanguageOption(code: 'fa-IR', name: 'Persian (IR)', flag: '🇮🇷', nativeName: 'فارسی (ایران)'),
    RegionLanguageOption(code: 'he-IL', name: 'Hebrew (IL)', flag: '🇮🇱', nativeName: 'עברית (ישראל)'),
    RegionLanguageOption(code: 'tr-TR', name: 'Turkish (TR)', flag: '🇹🇷', nativeName: 'Türkçe (Türkiye)'),
    RegionLanguageOption(code: 'ja-JP', name: 'Japanese (JP)', flag: '🇯🇵', nativeName: '日本語 (日本)'),
    RegionLanguageOption(code: 'zh-CN', name: 'Chinese (CN)', flag: '🇨🇳', nativeName: '中文 (简体)'),
    RegionLanguageOption(code: 'ko-KR', name: 'Korean (KR)', flag: '🇰🇷', nativeName: '한국어 (대한민국)'),
    RegionLanguageOption(code: 'id-ID', name: 'Indonesian (ID)', flag: '🇮🇩', nativeName: 'Bahasa Indonesia'),
    RegionLanguageOption(code: 'ms-MY', name: 'Malay (MY)', flag: '🇲🇾', nativeName: 'Bahasa Melayu'),
    RegionLanguageOption(code: 'en-SG', name: 'English (SG)', flag: '🇸🇬', nativeName: 'English (Singapore)'),
    RegionLanguageOption(code: 'th-TH', name: 'Thai (TH)', flag: '🇹🇭', nativeName: 'ไทย (ประเทศไทย)'),
    RegionLanguageOption(code: 'vi-VN', name: 'Vietnamese (VN)', flag: '🇻🇳', nativeName: 'Tiếng Việt'),
    RegionLanguageOption(code: 'fil-PH', name: 'Filipino (PH)', flag: '🇵🇭', nativeName: 'Filipino (Pilipinas)'),
    RegionLanguageOption(code: 'ta-IN', name: 'Tamil (IN)', flag: '🇮🇳', nativeName: 'தமிழ் (இந்தியா)'),

    // Americas
    RegionLanguageOption(code: 'en-US', name: 'English (US)', flag: '🇺🇸', nativeName: 'English (United States)'),
    RegionLanguageOption(code: 'en-CA', name: 'English (CA)', flag: '🇨🇦', nativeName: 'English (Canada)'),
    RegionLanguageOption(code: 'fr-CA', name: 'French (CA)', flag: '🇨🇦', nativeName: 'Français (Canada)'),
    RegionLanguageOption(code: 'es-MX', name: 'Spanish (MX)', flag: '🇲🇽', nativeName: 'Español (México)'),
    RegionLanguageOption(code: 'pt-BR', name: 'Portuguese (BR)', flag: '🇧🇷', nativeName: 'Português (Brasil)'),
    RegionLanguageOption(code: 'es-AR', name: 'Spanish (AR)', flag: '🇦🇷', nativeName: 'Español (Argentina)'),
    RegionLanguageOption(code: 'es-CO', name: 'Spanish (CO)', flag: '🇨🇴', nativeName: 'Español (Colombia)'),
    RegionLanguageOption(code: 'es-CL', name: 'Spanish (CL)', flag: '🇨🇱', nativeName: 'Español (Chile)'),
    RegionLanguageOption(code: 'es-PE', name: 'Spanish (PE)', flag: '🇵🇪', nativeName: 'Español (Perú)'),
    RegionLanguageOption(code: 'es-VE', name: 'Spanish (VE)', flag: '🇻🇪', nativeName: 'Español (Venezuela)'),

    // Europe
    RegionLanguageOption(code: 'en-GB', name: 'English (UK)', flag: '🇬🇧', nativeName: 'English (United Kingdom)'),
    RegionLanguageOption(code: 'de-DE', name: 'German (DE)', flag: '🇩🇪', nativeName: 'Deutsch (Deutschland)'),
    RegionLanguageOption(code: 'fr-FR', name: 'French (FR)', flag: '🇫🇷', nativeName: 'Français (France)'),
    RegionLanguageOption(code: 'es-ES', name: 'Spanish (ES)', flag: '🇪🇸', nativeName: 'Español (España)'),
    RegionLanguageOption(code: 'it-IT', name: 'Italian (IT)', flag: '🇮🇹', nativeName: 'Italiano (Italia)'),
    RegionLanguageOption(code: 'pt-PT', name: 'Portuguese (PT)', flag: '🇵🇹', nativeName: 'Português (Portugal)'),
    RegionLanguageOption(code: 'ru-RU', name: 'Russian (RU)', flag: '🇷🇺', nativeName: 'Русский (Россия)'),
    RegionLanguageOption(code: 'nl-NL', name: 'Dutch (NL)', flag: '🇳🇱', nativeName: 'Nederlands (Nederland)'),
    RegionLanguageOption(code: 'sv-SE', name: 'Swedish (SE)', flag: '🇸🇪', nativeName: 'Svenska (Sverige)'),
    RegionLanguageOption(code: 'no-NO', name: 'Norwegian (NO)', flag: '🇳🇴', nativeName: 'Norsk (Norge)'),
    RegionLanguageOption(code: 'da-DK', name: 'Danish (DK)', flag: '🇩🇰', nativeName: 'Dansk (Danmark)'),
    RegionLanguageOption(code: 'fi-FI', name: 'Finnish (FI)', flag: '🇫🇮', nativeName: 'Suomi (Suomi)'),
    RegionLanguageOption(code: 'pl-PL', name: 'Polish (PL)', flag: '🇵🇱', nativeName: 'Polski (Polska)'),
    RegionLanguageOption(code: 'ro-RO', name: 'Romanian (RO)', flag: '🇷🇴', nativeName: 'Română (România)'),
    RegionLanguageOption(code: 'cs-CZ', name: 'Czech (CZ)', flag: '🇨🇿', nativeName: 'Čeština (Česko)'),
    RegionLanguageOption(code: 'hu-HU', name: 'Hungarian (HU)', flag: '🇭🇺', nativeName: 'Magyar (Magyarország)'),
    RegionLanguageOption(code: 'el-GR', name: 'Greek (GR)', flag: '🇬🇷', nativeName: 'Ελληνικά (Ελλάδα)'),
    RegionLanguageOption(code: 'uk-UA', name: 'Ukrainian (UA)', flag: '🇺🇦', nativeName: 'Українська (Україна)'),
    RegionLanguageOption(code: 'en-IE', name: 'English (IE)', flag: '🇮🇪', nativeName: 'English (Ireland)'),
    RegionLanguageOption(code: 'de-AT', name: 'German (AT)', flag: '🇦🇹', nativeName: 'Deutsch (Österreich)'),
    RegionLanguageOption(code: 'de-CH', name: 'German (CH)', flag: '🇨🇭', nativeName: 'Deutsch (Schweiz)'),

    // Oceania
    RegionLanguageOption(code: 'en-AU', name: 'English (AU)', flag: '🇦🇺', nativeName: 'English (Australia)'),
    RegionLanguageOption(code: 'en-NZ', name: 'English (NZ)', flag: '🇳🇿', nativeName: 'English (New Zealand)'),

    // Africa
    RegionLanguageOption(code: 'en-ZA', name: 'English (ZA)', flag: '🇿🇦', nativeName: 'English (South Africa)'),
    RegionLanguageOption(code: 'en-NG', name: 'English (NG)', flag: '🇳🇬', nativeName: 'English (Nigeria)'),
    RegionLanguageOption(code: 'en-GH', name: 'English (GH)', flag: '🇬🇭', nativeName: 'English (Ghana)'),
    RegionLanguageOption(code: 'am-ET', name: 'Amharic (ET)', flag: '🇪🇹', nativeName: 'አማርኛ (ኢትዮጵያ)'),
    RegionLanguageOption(code: 'sw-KE', name: 'Swahili (KE)', flag: '🇰🇪', nativeName: 'Kiswahili (Kenya)'),
    RegionLanguageOption(code: 'ar-MA', name: 'Arabic (MA)', flag: '🇲🇦', nativeName: 'العربية (المغرب)'),
  ];

  const RegionLanguageSelectorDialog({
    super.key,
    required this.currentSourceLang,
    required this.currentTargetLang,
    required this.onSave,
  });

  @override
  State<RegionLanguageSelectorDialog> createState() => _RegionLanguageSelectorDialogState();
}

class _RegionLanguageSelectorDialogState extends State<RegionLanguageSelectorDialog> {
  late String _selectedSource;
  late String _selectedTarget;
  String _searchFilter = '';

  List<RegionLanguageOption> get regions => RegionLanguageSelectorDialog.regions;

  @override
  void initState() {
    super.initState();
    _selectedSource = widget.currentSourceLang;
    _selectedTarget = widget.currentTargetLang;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.public, color: Color(0xFF6366F1), size: 24),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Global Region & Language (50+ Countries)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.signalTextPrimary),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('50+ Countries', style: TextStyle(color: Color(0xFF1E60F4), fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Select speaking and target region dialects for real-time AI Voice translation',
                style: TextStyle(fontSize: 11, color: AppTheme.signalTextSecondary),
              ),
              const SizedBox(height: 12),

              // Search Filter Bar
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: TextField(
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    icon: Icon(Icons.search, size: 18, color: Colors.black45),
                    hintText: 'Search country or language (e.g. Bangladesh, UK)...',
                    hintStyle: TextStyle(color: Colors.black38, fontSize: 12),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (val) => setState(() => _searchFilter = val.trim().toLowerCase()),
                ),
              ),
              const SizedBox(height: 14),

              // Source Language Selector
              const Text('My Speaking Language & Region:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 6),
              _buildDropdown(
                value: _selectedSource,
                onChanged: (val) {
                  if (val != null) setState(() => _selectedSource = val);
                },
              ),
              const SizedBox(height: 14),

              // Target Language Selector
              const Text('Target Translation Language & Region:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 6),
              _buildDropdown(
                value: _selectedTarget,
                onChanged: (val) {
                  if (val != null) setState(() => _selectedTarget = val);
                },
              ),
              const SizedBox(height: 20),

              // Save / Cancel Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                    onPressed: () {
                      widget.onSave(_selectedSource, _selectedTarget);
                      Navigator.of(context).pop();
                    },
                    child: const Text('Save Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({required String value, required ValueChanged<String?> onChanged}) {
    final filteredRegions = _searchFilter.isEmpty
        ? regions
        : regions.where((r) =>
            r.name.toLowerCase().contains(_searchFilter) ||
            r.nativeName.toLowerCase().contains(_searchFilter) ||
            r.code.toLowerCase().contains(_searchFilter)).toList();

    final availableRegions = filteredRegions.isNotEmpty ? filteredRegions : regions;
    final currentValue = availableRegions.any((r) => r.code == value) ? value : availableRegions.first.code;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentValue,
          isExpanded: true,
          menuMaxHeight: 320,
          onChanged: onChanged,
          items: availableRegions.map((item) {
            return DropdownMenuItem<String>(
              value: item.code,
              child: Row(
                children: [
                  Text(item.flag, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                  Text(item.nativeName, style: const TextStyle(fontSize: 11, color: Colors.black45)),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
