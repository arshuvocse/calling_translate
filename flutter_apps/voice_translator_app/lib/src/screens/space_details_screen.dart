import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import 'voice_room_screen.dart';
import 'video_room_screen.dart';
import 'user_profile_screen.dart';
import 'app_settings_screen.dart';
import 'signal_chat_list_screen.dart';
import 'active_rooms_screen.dart';

class SpaceDetailsScreen extends StatelessWidget {
  final Function(String route)? onNavigate;

  const SpaceDetailsScreen({super.key, this.onNavigate});

  void _openSignal(BuildContext context) {
    if (onNavigate != null) {
      onNavigate!.call('signal');
    } else {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SignalChatListScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final totalMembers = appState.users.isNotEmpty ? appState.users.length : 28;

    return Scaffold(
      backgroundColor: AppTheme.signalBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.signalTextPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Design Team',
              style: TextStyle(color: AppTheme.signalTextPrimary, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Space',
              style: TextStyle(color: AppTheme.signalTextSecondary, fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_outlined, color: AppTheme.signalTextPrimary),
            onPressed: () => _showJoinSpaceModal(context),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            children: [
              // Space Glowing Core Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppTheme.purpleGradient,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.4),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.hub, color: Colors.white, size: 32),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const _MemberAvatar(color: Colors.pinkAccent),
                        const _MemberAvatar(color: Colors.purpleAccent),
                        const _MemberAvatar(color: Colors.blueAccent),
                        const _MemberAvatar(color: Colors.tealAccent),
                        const SizedBox(width: 8),
                        Text(
                          '$totalMembers Members • Live Online',
                          style: const TextStyle(color: AppTheme.signalTextSecondary, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Feature Grid (6 Cards matching Screen 4)
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.0,
                children: [
                  _buildFeatureCard(
                    icon: Icons.chat_bubble_rounded,
                    title: 'Chat',
                    subtext: '',
                    color: const Color(0xFF6366F1),
                    onTap: () => _openSignal(context),
                  ),
                  _buildFeatureCard(
                    icon: Icons.mic_rounded,
                    title: 'Voice Room',
                    subtext: '8 in room',
                    color: const Color(0xFF10B981),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const VoiceRoomScreen(roomName: 'Design Team'),
                        ),
                      );
                    },
                  ),
                  _buildFeatureCard(
                    icon: Icons.videocam_rounded,
                    title: 'Video Room',
                    subtext: 'Join now',
                    color: const Color(0xFF6366F1),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const VideoRoomScreen(roomName: 'Product Discussion'),
                        ),
                      );
                    },
                  ),
                  _buildFeatureCard(
                    icon: Icons.folder_rounded,
                    title: 'Files & Media',
                    subtext: 'Shared files',
                    color: const Color(0xFFF59E0B),
                    onTap: () => _showInfoSheet(context, 'Space Files & Media', 'Shared documents, voice recordings, and translated transcripts from this space appear here.'),
                  ),
                  _buildFeatureCard(
                    icon: Icons.assignment_rounded,
                    title: 'Tasks',
                    subtext: 'Action items',
                    color: const Color(0xFFEC4899),
                    onTap: () => _showInfoSheet(context, 'Space Tasks', 'Assign collaborative follow-up tasks and translation milestones for members of this space.'),
                  ),
                  _buildFeatureCard(
                    icon: Icons.calendar_today_rounded,
                    title: 'Events',
                    subtext: 'Schedule',
                    color: const Color(0xFFEF4444),
                    onTap: () => _showInfoSheet(context, 'Upcoming Space Events', 'Schedule recurring multilingual meetings and voice rooms with calendar reminders.'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Bottom 2 Action Buttons Side-by-Side: Members & Settings
              Row(
                children: [
                  Expanded(
                    child: _buildWideActionButton(
                      icon: Icons.people_alt_rounded,
                      label: 'Members',
                      onTap: () => _showMembersSheet(context, appState),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildWideActionButton(
                      icon: Icons.settings_rounded,
                      label: 'Settings',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AppSettingsScreen())),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildSpaceBottomNav(context),
    );
  }

  Widget _buildWideActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(color: Color(0x04000000), blurRadius: 4, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF6366F1), size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpaceBottomNav(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildSpaceNavItem(
              icon: Icons.blur_on_rounded,
              label: 'Galaxy',
              isSelected: false,
              onTap: () => Navigator.of(context).maybePop(),
            ),
            _buildSpaceNavItem(
              icon: Icons.chat_bubble_rounded,
              label: 'Signal',
              isSelected: false,
              onTap: () => onNavigate?.call('signal'),
            ),
            // Central glowing button (+)
            GestureDetector(
              onTap: () => _showJoinSpaceModal(context),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppTheme.purpleGradient,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7F32FF).withValues(alpha: 0.4),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
              ),
            ),
            _buildSpaceNavItem(
              icon: Icons.donut_large_rounded,
              label: 'Orbit',
              isSelected: true,
              onTap: () => _showJoinSpaceModal(context),
            ),
            _buildSpaceNavItem(
              icon: Icons.person_outline_rounded,
              label: 'Profile',
              isSelected: false,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UserProfileScreen())),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpaceNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    const activeColor = Color(0xFF6366F1);
    const inactiveColor = Color(0xFF94A3B8);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? activeColor : inactiveColor,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? activeColor : inactiveColor,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String subtext,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(color: AppTheme.signalTextPrimary, fontSize: 12, fontWeight: FontWeight.bold),
            ),
            if (subtext.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                subtext,
                style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildJoinOptionTile(BuildContext context, IconData icon, String title, String subtitle, Color color, {VoidCallback? onTap}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.black45)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.black26),
      onTap: onTap ?? () {},
    );
  }

  void _showJoinSpaceModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Join a Space', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Text('Choose a way to join', style: TextStyle(color: Colors.black45, fontSize: 12)),
              const SizedBox(height: 16),
              _buildJoinOptionTile(
                modalContext,
                Icons.format_list_bulleted,
                'Enter Space Code',
                'Enter 6-8 digit code',
                const Color(0xFF6366F1),
                onTap: () {
                  Navigator.pop(modalContext);
                  _showEnterCodeDialog(context);
                },
              ),
              _buildJoinOptionTile(
                modalContext,
                Icons.qr_code_scanner,
                'Scan QR Code',
                'Scan and join instantly',
                const Color(0xFF8B5CF6),
                onTap: () {
                  Navigator.pop(modalContext);
                  _showEnterCodeDialog(context);
                },
              ),
              _buildJoinOptionTile(
                modalContext,
                Icons.graphic_eq,
                'Join Nearby Spaces',
                'Find spaces near you',
                const Color(0xFF6366F1),
                onTap: () {
                  Navigator.pop(modalContext);
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ActiveRoomsScreen()));
                },
              ),
              _buildJoinOptionTile(
                modalContext,
                Icons.link,
                'Join with Invite Link',
                'Open a link to join',
                const Color(0xFF3B82F6),
                onTap: () {
                  Navigator.pop(modalContext);
                  _showEnterCodeDialog(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEnterCodeDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Enter Space Code'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'e.g. SP-8K2M9'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final code = controller.text.trim();
              if (code.isNotEmpty) {
                final appState = Provider.of<AppState>(context, listen: false);
                final res = await appState.joinSpace(code);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(res != null ? 'Joined space ${res.name}!' : 'Space not found with code $code')),
                  );
                }
              }
            },
            child: const Text('Join'),
          ),
        ],
      ),
    ).whenComplete(() => controller.dispose());
  }

  void _showInfoSheet(BuildContext context, String title, String message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.signalTextPrimary)),
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(fontSize: 13.5, color: AppTheme.signalTextSecondary, height: 1.4)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done')),
            ),
          ],
        ),
      ),
    );
  }

  void _showMembersSheet(BuildContext context, AppState appState) {
    final members = appState.users;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Space Members (${members.length})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (members.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No members synced yet.', style: TextStyle(color: AppTheme.signalTextSecondary)),
              )
            else
              SizedBox(
                height: 220,
                child: ListView.builder(
                  itemCount: members.length,
                  itemBuilder: (_, i) {
                    final u = members[i];
                    return ListTile(
                      leading: CircleAvatar(child: Text(u.displayName.isNotEmpty ? u.displayName[0].toUpperCase() : 'U')),
                      title: Text(u.displayName),
                      subtitle: Text('${u.preferredSourceLanguage} → ${u.preferredTargetLanguage}'),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

}

class _MemberAvatar extends StatelessWidget {
  final Color color;

  const _MemberAvatar({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 2),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
    );
  }
}
