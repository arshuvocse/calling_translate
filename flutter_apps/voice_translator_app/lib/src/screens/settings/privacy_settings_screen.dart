import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../theme/app_theme.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  static const _prefsKey = 'skayhigh_privacy_prefs_v1';
  final ApiClient _api = ApiClient();

  String _postVisibility = 'Friends';
  String _contactPermission = 'Everyone';
  String _profileVisibility = 'Public';
  String _statusVisibility = 'Everyone';
  bool _readReceipts = true;
  bool _searchEngineIndexing = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _postVisibility = prefs.getString('${_prefsKey}_post') ?? _postVisibility;
          _readReceipts = prefs.getBool('${_prefsKey}_receipts') ?? _readReceipts;
          _searchEngineIndexing = prefs.getBool('${_prefsKey}_search') ?? _searchEngineIndexing;
        });
      }
    } catch (_) {}

    if (!mounted) return;
    final token = context.read<AppState>().currentUser?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) return;

    final remote = await _api.fetchUserSettings(token);
    if (remote != null && mounted) {
      setState(() {
        _profileVisibility = remote['isPrivateProfile'] == true ? 'Private' : 'Public';
        _contactPermission = remote['allowDirectMessages']?.toString() ?? _contactPermission;
        _statusVisibility = (remote['showOnlineStatus'] == false) ? 'Only me' : 'Everyone';
      });
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('${_prefsKey}_post', _postVisibility);
      await prefs.setBool('${_prefsKey}_receipts', _readReceipts);
      await prefs.setBool('${_prefsKey}_search', _searchEngineIndexing);
    } catch (_) {}

    if (!mounted) return;
    final token = context.read<AppState>().currentUser?.token;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      final ok = await _api.updateUserSettings(token, {
        'isPrivateProfile': _profileVisibility == 'Private',
        'allowDirectMessages': _contactPermission,
        'showOnlineStatus': _statusVisibility != 'Only me',
        'showLastSeen': _statusVisibility != 'Only me',
      });
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to sync privacy settings. Saved locally only.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _selectOption({
    required String title,
    required String currentValue,
    required List<String> options,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.cardBorderColor(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimary(context)),
              ),
              const SizedBox(height: 12),
              ...options.map((opt) {
                final isSelected = opt.startsWith(currentValue);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? const Color(0xFF2563EB) : AppTheme.textPrimary(context),
                      fontSize: 15,
                    ),
                  ),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: Color(0xFF2563EB), size: 20) : null,
                  onTap: () {
                    onSelected(opt);
                    Navigator.pop(ctx);
                    _saveSettings();
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.cardBg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.textPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Privacy',
          style: TextStyle(
            color: AppTheme.textPrimary(context),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.cardBorderColor(context), height: 1),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Audience & Visibility',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context)),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorderColor(context)),
            ),
            child: Column(
              children: [
                _buildPrivacyTile(
                  title: 'Who can see your posts',
                  currentValue: _postVisibility,
                  icon: Icons.visibility_outlined,
                  onTap: () {
                    _selectOption(
                      title: 'Who can see your posts',
                      currentValue: _postVisibility,
                      options: ['Public (Anyone on or off SkayHigh)', 'Friends', 'Only Me'],
                      onSelected: (val) => setState(() => _postVisibility = val.split(' ')[0]),
                    );
                  },
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                _buildPrivacyTile(
                  title: 'Who can contact you',
                  currentValue: _contactPermission,
                  icon: Icons.chat_outlined,
                  onTap: () {
                    _selectOption(
                      title: 'Who can contact you',
                      currentValue: _contactPermission,
                      options: ['Everyone', 'Friends of Friends', 'Only Friends'],
                      onSelected: (val) => setState(() => _contactPermission = val),
                    );
                  },
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                _buildPrivacyTile(
                  title: 'Profile visibility',
                  currentValue: _profileVisibility,
                  icon: Icons.person_outline,
                  onTap: () {
                    _selectOption(
                      title: 'Profile visibility',
                      currentValue: _profileVisibility,
                      options: ['Public', 'Private (Only followers can see posts)'],
                      onSelected: (val) => setState(() => _profileVisibility = val.split(' ')[0]),
                    );
                  },
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                _buildPrivacyTile(
                  title: 'See your status',
                  currentValue: _statusVisibility,
                  icon: Icons.circle_outlined,
                  onTap: () {
                    _selectOption(
                      title: 'See your active status',
                      currentValue: _statusVisibility,
                      options: ['Everyone', 'Friends', 'Only me'],
                      onSelected: (val) => setState(() => _statusVisibility = val),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Interactions & Permissions',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context)),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorderColor(context)),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _readReceipts,
                  onChanged: (val) {
                    setState(() => _readReceipts = val);
                    _saveSettings();
                  },
                  title: Text('Read Receipts', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('Let others know when you have read their messages', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _searchEngineIndexing,
                  onChanged: (val) {
                    setState(() => _searchEngineIndexing = val);
                    _saveSettings();
                  },
                  title: Text('Search Engine Indexing', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('Allow search engines outside SkayHigh to link to your profile', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyTile({
    required String title,
    required String currentValue,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated(context),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: const Color(0xFF2563EB), size: 20),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(currentValue, style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: AppTheme.textMuted(context), size: 20),
        ],
      ),
      onTap: onTap,
    );
  }
}
