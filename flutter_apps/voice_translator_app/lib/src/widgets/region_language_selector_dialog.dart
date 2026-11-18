import 'package:flutter/material.dart';
import '../services/global_countries_data.dart';
import '../services/language_config.dart';
import '../theme/app_theme.dart';

class RegionLanguageOption {
  final String code;
  final String name;
  final String flag;
  final String nativeName;
  final String languageLabel;
  final String searchText;

  const RegionLanguageOption({
    required this.code,
    required this.name,
    required this.flag,
    required this.nativeName,
    required this.languageLabel,
    required this.searchText,
  });
}

class RegionLanguageSelectorDialog extends StatefulWidget {
  final String currentSourceLang;
  final String currentTargetLang;
  final Function(String sourceLang, String targetLang) onSave;

  static final List<RegionLanguageOption> regions = _buildRegions();

  static List<RegionLanguageOption> _buildRegions() {
    final list = <RegionLanguageOption>[];
    final seenCodes = <String>{};

    // 1) All 193 countries (keeps 'Country (CC)' display formatting)
    for (final c in GlobalCountriesData.allCountries) {
      final langInfo = LanguageConfig.resolve(c.defaultLanguageCode);
      final langPart = langInfo.nativeName.isNotEmpty && langInfo.nativeName != langInfo.displayName
          ? '${langInfo.displayName} • ${langInfo.nativeName}'
          : langInfo.displayName;
      final searchable = '${c.name} ${c.code} ${c.dialCode} ${c.currency} ${c.defaultLanguageCode} ${langInfo.displayName} ${langInfo.nativeName}'
          .toLowerCase();
      seenCodes.add(c.defaultLanguageCode.toLowerCase());
      list.add(RegionLanguageOption(
        code: c.defaultLanguageCode,
        name: '${c.name} (${c.code})',
        flag: c.flag,
        nativeName: '${langInfo.displayName} • ${c.dialCode}',
        languageLabel: langPart,
        searchText: searchable,
      ));
    }

    // 2) Add curated dialects from LanguageConfig not directly mapped as a country default (e.g. fr-CA, ta-IN, zh-TW, yue-HK)
    for (final lang in LanguageConfig.languages) {
      if (seenCodes.add(lang.code.toLowerCase())) {
        final searchable = '${lang.displayName} ${lang.nativeName} ${lang.code}'.toLowerCase();
        list.add(RegionLanguageOption(
          code: lang.code,
          name: lang.displayName,
          flag: lang.flagEmoji,
          nativeName: lang.nativeName,
          languageLabel: lang.displayName,
          searchText: searchable,
        ));
      }
    }
    return list;
  }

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
    _selectedSource = _resolveRegionCode(widget.currentSourceLang);
    _selectedTarget = _resolveRegionCode(widget.currentTargetLang);
  }

  String _resolveRegionCode(String raw) {
    final normalizedRaw = raw.trim();
    final exactRaw = regions.where((r) => r.code.toLowerCase() == normalizedRaw.toLowerCase()).firstOrNull;
    if (exactRaw != null) return exactRaw.code;

    final resolved = LanguageConfig.resolve(normalizedRaw).code;
    final exactResolved = regions.where((r) => r.code.toLowerCase() == resolved.toLowerCase()).firstOrNull;
    if (exactResolved != null) return exactResolved.code;

    final prefix = resolved.split(RegExp(r'[-_]')).first.toLowerCase();
    for (final r in regions) {
      if (r.code.split(RegExp(r'[-_]')).first.toLowerCase() == prefix) return r.code;
    }
    return regions.first.code;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: bottomInset),
      duration: const Duration(milliseconds: 150),
      child: Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440, maxHeight: 620),
          child: SingleChildScrollView(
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
                      'Global Region & Language (193 Countries 🌍)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.signalTextPrimary),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('193 Countries', style: TextStyle(color: Color(0xFF1E60F4), fontSize: 10, fontWeight: FontWeight.bold)),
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
                    hintText: 'Search country or language (e.g. Bangla, Saudi, UK)...',
                    hintStyle: TextStyle(color: Colors.black38, fontSize: 12),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (val) => setState(() => _searchFilter = val.trim().toLowerCase()),
                ),
              ),
              if (_searchFilter.isNotEmpty) ...[
                const SizedBox(height: 6),
                Builder(
                  builder: (_) {
                    final matches = regions.where((r) => r.searchText.contains(_searchFilter)).toList();
                    final top = matches.isNotEmpty ? matches.first : null;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          matches.isNotEmpty
                              ? 'Found ${matches.length} matching countries — tap quick-apply or dropdown below'
                              : 'No country or language matched "$_searchFilter" — showing all 195',
                          style: TextStyle(
                            fontSize: 11,
                            color: matches.isNotEmpty ? const Color(0xFF059669) : const Color(0xFFD97706),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (top != null) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ActionChip(
                                avatar: Text(top.flag, style: const TextStyle(fontSize: 13)),
                                label: Text('Speak: ${top.code}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                onPressed: () => setState(() => _selectedSource = top.code),
                                visualDensity: VisualDensity.compact,
                              ),
                              ActionChip(
                                avatar: Text(top.flag, style: const TextStyle(fontSize: 13)),
                                label: Text('Target: ${top.code}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                onPressed: () => setState(() => _selectedTarget = top.code),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
              const SizedBox(height: 12),

              // Source Language Selector
              Row(
                children: [
                  const Expanded(
                    child: Text('My Speaking Language & Region:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        final tmp = _selectedSource;
                        _selectedSource = _selectedTarget;
                        _selectedTarget = tmp;
                      });
                    },
                    icon: const Icon(Icons.swap_vert_rounded, size: 16),
                    label: const Text('Swap', style: TextStyle(fontSize: 11.5)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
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

              // Save / Cancel Buttons (Wrap prevents horizontal overflow on narrow 360px phones)
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
                    ),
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
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildDropdown({required String value, required ValueChanged<String?> onChanged}) {
    final filteredRegions = _searchFilter.isEmpty
        ? regions
        : regions.where((r) => r.searchText.contains(_searchFilter)).toList();

    final baseList = filteredRegions.isNotEmpty ? filteredRegions : regions;
    final availableRegions = <RegionLanguageOption>[];
    final seenCodes = <String>{};

    // Always keep the active selection in items so searching for the other
    // field's country never silently switches this dropdown's displayed value.
    if (!baseList.any((r) => r.code == value)) {
      final currentMatch = regions.where((r) => r.code == value).firstOrNull;
      if (currentMatch != null && seenCodes.add(currentMatch.code)) {
        availableRegions.add(currentMatch);
      }
    }
    for (final r in baseList) {
      if (seenCodes.add(r.code)) {
        availableRegions.add(r);
      }
    }

    final currentValue = availableRegions.any((r) => r.code == value)
        ? value
        : availableRegions.first.code;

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
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    flex: 2,
                    child: Text(
                      item.nativeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontSize: 10.5, color: Colors.black54),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
