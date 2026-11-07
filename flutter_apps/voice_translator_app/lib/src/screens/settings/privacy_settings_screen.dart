import 'package:flutter/material.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  String _postVisibility = 'Friends';
  String _contactPermission = 'Everyone';
  String _profileVisibility = 'Public';
  String _statusVisibility = 'Only me';
  bool _readReceipts = true;
  bool _searchEngineIndexing = true;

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
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 12),
              ...options.map((opt) {
                final isSelected = opt == currentValue;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? const Color(0xFF2563EB) : const Color(0xFF0F172A),
                      fontSize: 15,
                    ),
                  ),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: Color(0xFF2563EB), size: 20) : null,
                  onTap: () {
                    onSelected(opt);
                    Navigator.pop(ctx);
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Privacy',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Audience & Visibility',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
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
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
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
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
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
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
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

          const Text(
            'Interactions & Permissions',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _readReceipts,
                  onChanged: (val) => setState(() => _readReceipts = val),
                  title: const Text('Read Receipts', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('Let others know when you have read their messages', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _searchEngineIndexing,
                  onChanged: (val) => setState(() => _searchEngineIndexing = val),
                  title: const Text('Search Engine Indexing', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: const Text('Allow search engines outside SkayHigh to link to your profile', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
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
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: const Color(0xFF2563EB), size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A))),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(currentValue, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: Color(0xFF94A3B8), size: 20),
        ],
      ),
      onTap: onTap,
    );
  }
}

