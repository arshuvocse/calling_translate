import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models/community_models.dart';
import 'community_announcements_screen.dart';
import 'community_members_screen.dart';

class CommunitySettingsScreen extends StatelessWidget {
  final CommunityDetailModel community;

  const CommunitySettingsScreen({super.key, required this.community});

  Future<void> _showEditCommunityDialog(BuildContext context) async {
    final nameCtrl = TextEditingController(text: community.name);
    final descCtrl = TextEditingController(text: community.description ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Edit Community'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Community Name', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dCtx, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true && context.mounted) {
      final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
      if (token.isNotEmpty && !token.startsWith('demo-')) {
        final ok = await ApiClient().updateCommunity(
          token,
          community.id,
          name: nameCtrl.text.trim(),
          description: descCtrl.text.trim(),
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(ok ? 'Community updated!' : 'Only admins can update community.')),
          );
        }
      }
    }
    nameCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Community Settings',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Top Community Card (Screen 9)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 3)),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      community.coverImageUrl ??
                          'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=300&q=80',
                      width: 54,
                      height: 54,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 54,
                        height: 54,
                        color: const Color(0xFFEFF6FF),
                        child: const Icon(Icons.groups_rounded, color: Color(0xFF2563EB)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          community.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${community.currentGroupsCount} groups • ${_formatCount(community.totalMembersCount)} members',
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Settings Options List (Matching Screen 9)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  _buildSettingTile(
                    icon: Icons.edit_note_rounded,
                    title: 'Edit Community',
                    subtitle: 'Name, description, cover photo',
                    onTap: () => _showEditCommunityDialog(context),
                  ),
                  _buildDivider(),
                  _buildSettingTile(
                    icon: Icons.people_outline_rounded,
                    title: 'Members',
                    trailingBadge: _formatCount(community.totalMembersCount),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CommunityMembersScreen(communityId: community.id, initialTabIndex: 0),
                        ),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildSettingTile(
                    icon: Icons.shield_outlined,
                    title: 'Admins',
                    trailingBadge: '${community.adminsCount}',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CommunityMembersScreen(communityId: community.id, initialTabIndex: 1),
                        ),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildSettingTile(
                    icon: Icons.tune_rounded,
                    title: 'Group Settings',
                    subtitle: 'Default permissions and posting rules',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Group permissions & settings active.')),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildSettingTile(
                    icon: Icons.campaign_outlined,
                    title: 'Announcements',
                    subtitle: 'Pinned broadcasts for all groups',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CommunityAnnouncementsScreen(communityId: community.id),
                        ),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildSettingTile(
                    icon: Icons.folder_shared_outlined,
                    title: 'Manage Groups',
                    trailingBadge: '${community.currentGroupsCount}/${community.groupLimit}',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Managing ${community.currentGroupsCount} groups in community.')),
                      );
                    },
                  ),
                  _buildDivider(),
                  _buildSettingTile(
                    icon: Icons.logout_rounded,
                    title: 'Leave Community',
                    titleColor: const Color(0xFFDC2626),
                    iconColor: const Color(0xFFDC2626),
                    onTap: () {
                      _showLeaveConfirmation(context);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    String? trailingBadge,
    Color? titleColor,
    Color? iconColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (iconColor ?? const Color(0xFF2563EB)).withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor ?? const Color(0xFF2563EB), size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.bold,
          color: titleColor ?? const Color(0xFF0F172A),
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingBadge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                trailingBadge,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
              ),
            ),
          const SizedBox(width: 6),
          const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
        ],
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, indent: 56, endIndent: 16, color: Color(0xFFF1F5F9));
  }

  void _showLeaveConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Community?'),
        content: const Text('Are you sure you want to leave this community? You will lose access to all specialized groups.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Leave', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count.toString();
  }
}

