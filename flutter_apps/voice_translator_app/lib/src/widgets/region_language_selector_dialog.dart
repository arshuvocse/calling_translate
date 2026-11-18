import 'package:flutter/material.dart';
import '../services/global_countries_data.dart';
import '../services/language_config.dart';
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

  static final List<RegionLanguageOption> regions = GlobalCountriesData.allCountries.map((c) {
    return RegionLanguageOption(
      code: c.defaultLanguageCode,
      name: '${c.name} (${c.code})',
      flag: c.flag,
      nativeName: '${c.name} • ${c.dialCode} [${c.currency}]',
    );
  }).toList();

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
    final resolved = LanguageConfig.resolve(raw).code;
    if (regions.any((r) => r.code.toLowerCase() == resolved.toLowerCase())) {
      return regions.firstWhere((r) => r.code.toLowerCase() == resolved.toLowerCase()).code;
    }
    final prefix = resolved.split(RegExp(r'[-_]')).first.toLowerCase();
    for (final r in regions) {
      if (r.code.toLowerCase().startsWith(prefix)) return r.code;
    }
    return regions.first.code;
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
