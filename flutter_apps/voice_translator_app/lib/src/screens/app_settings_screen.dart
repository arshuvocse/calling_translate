import '../widgets/moodko_bird_logo.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/region_language_selector_dialog.dart';
import 'all_settings_detailed_screen.dart';
import 'friends_screen.dart';
import 'kyc/kyc_intro_landing_screen.dart';
import 'exchange/p2p_agent_profile_screen.dart';
import 'deals/secure_deal_shell_screen.dart';
import 'settings/account_security_screen.dart';
import 'settings/activity_log_screen.dart';
import 'settings/blocked_users_screen.dart';
import 'settings/data_storage_screen.dart';
import 'settings/deactivate_delete_screen.dart';
import 'settings/followers_following_screen.dart';
import 'settings/help_support_screen.dart';
import 'settings/notification_settings_screen.dart';
import 'settings/post_reach_screen.dart';
import 'settings/privacy_settings_screen.dart';
import 'settings/security_audit_dashboard_screen.dart';
import 'signal_chat_list_screen.dart';
import 'user_profile_screen.dart';
import 'video_feed_screen.dart';

class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _SettingsCategoryItem {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Widget Function() destination;

  const _SettingsCategoryItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.destination,
  });
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  String _searchQuery = '';
  int _selectedBottomNavIndex = 4; // 4: Profile tab active

  late final List<_SettingsCategoryItem> _categories;

  @override
  void initState() {
    super.initState();
    _categories = [
      _SettingsCategoryItem(
        id: 'language_region',
        title: 'Language & 193 Countries',
        subtitle: 'Change speaking & target translation dialect',
        icon: Icons.language_rounded,
        iconBg: const Color(0xFF0EA5E9),
        destination: () => const SizedBox.shrink(),
      ),
      _SettingsCategoryItem(
        id: 'account_security',
        title: 'Account & Security',
        subtitle: 'Password, 2FA, security',
        icon: Icons.shield_outlined,
        iconBg: const Color(0xFF2563EB), // Blue
        destination: () => const AccountSecurityScreen(),
      ),
      _SettingsCategoryItem(
        id: 'privacy',
        title: 'Privacy',
        subtitle: 'Who can see your info',
        icon: Icons.lock_outline,
        iconBg: const Color(0xFF0284C7), // Sky/Light Blue
        destination: () => const PrivacySettingsScreen(),
      ),
      _SettingsCategoryItem(
        id: 'notifications',
        title: 'Notifications',
        subtitle: 'Push, email, SMS',
        icon: Icons.notifications_outlined,
        iconBg: const Color(0xFFF97316), // Orange
        destination: () => const NotificationSettingsScreen(),
      ),
      _SettingsCategoryItem(
        id: 'blocked_users',
        title: 'Blocked Users',
        subtitle: 'Manage blocked accounts',
        icon: Icons.block_outlined,
        iconBg: const Color(0xFFEF4444), // Red
        destination: () => const BlockedUsersScreen(),
      ),
      _SettingsCategoryItem(
        id: 'followers_following',
        title: 'Followers & Following',
        subtitle: 'Manage your connections',
        icon: Icons.people_outline,
        iconBg: const Color(0xFF06B6D4), // Cyan
        destination: () => const FollowersFollowingScreen(),
      ),
      _SettingsCategoryItem(
        id: 'activity_log',
        title: 'Activity Log',
        subtitle: 'Your activity history',
        icon: Icons.history,
        iconBg: const Color(0xFF8B5CF6), // Purple
        destination: () => const ActivityLogScreen(),
      ),
      _SettingsCategoryItem(
        id: 'post_reach',
        title: 'Post Reach',
        subtitle: 'Check your post performance',
        icon: Icons.bar_chart,
        iconBg: const Color(0xFF10B981), // Green
        destination: () => const PostReachScreen(),
      ),
      _SettingsCategoryItem(
        id: 'data_storage',
        title: 'Data & Storage',
        subtitle: 'Manage your data',
        icon: Icons.storage_outlined,
        iconBg: const Color(0xFF14B8A6), // Teal
        destination: () => const DataStorageScreen(),
      ),
      _SettingsCategoryItem(
        id: 'help_support',
        title: 'Help & Support',
        subtitle: 'Get help or report a problem',
        icon: Icons.help_outline,
        iconBg: const Color(0xFF6366F1), // Indigo
        destination: () => const HelpSupportScreen(),
      ),
      _SettingsCategoryItem(
        id: 'p2p_agent_profile',
        title: 'P2P Agent & Merchant Profile',
        subtitle: 'Verified merchant profile, trades & escrow',
        icon: Icons.support_agent_rounded,
        iconBg: const Color(0xFF10B981), // Emerald Green
        destination: () => const P2pAgentProfileScreen(),
      ),
      _SettingsCategoryItem(
        id: 'secure_deals_wallet',
        title: 'Deals & Escrow Wallet',
        subtitle: 'Manage escrow deals and wallet balances',
        icon: Icons.handshake_rounded,
        iconBg: const Color(0xFF6366F1), // Indigo
        destination: () => const SecureDealShellScreen(),
      ),
      _SettingsCategoryItem(
        id: 'kyc_verification',
        title: 'KYC Identity Verification',
        subtitle: 'Passport, National ID, Face & Biometrics',
        icon: Icons.verified_user_rounded,
        iconBg: const Color(0xFF0284C7), // Sky Blue
        destination: () => const KycIntroLandingScreen(),
      ),
      _SettingsCategoryItem(
        id: 'all_settings_directory',
        title: 'All Settings & Directory',
        subtitle: 'Browse complete platform, privacy & KYC settings directory',
        icon: Icons.tune_rounded,
        iconBg: const Color(0xFF475569), // Slate
        destination: () => const AllSettingsDetailedScreen(),
      ),
      _SettingsCategoryItem(
        id: 'security_audit_armor',
        title: 'Security & Anti-Hack Armor',
        subtitle: 'Live defense telemetry & emergency lock',
        icon: Icons.security_rounded,
        iconBg: const Color(0xFF0F766E),
        destination: () => const SecurityAuditDashboardScreen(),
      ),
      _SettingsCategoryItem(
        id: 'deactivate_delete',
        title: 'Deactivate or Delete Account',
        subtitle: 'Manage your account status',
        icon: Icons.delete_outline,
        iconBg: const Color(0xFFF43F5E), // Rose
        destination: () => const DeactivateDeleteScreen(),
      ),
    ];
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onBottomNavTapped(int index) {
    if (index == _selectedBottomNavIndex) return;
    setState(() => _selectedBottomNavIndex = index);

    switch (index) {
      case 0: // Home
        Navigator.of(context).popUntil((route) => route.isFirst);
        break;
      case 1: // Video
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const VideoFeedScreen()),
        );
        break;
      case 2: // Friends
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FriendsScreen()),
        );
        break;
      case 3: // Messages
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SignalChatListScreen()),
        );
        break;
      case 4: // Profile
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const UserProfileScreen()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final userName = (appState.currentUser?.displayName.isNotEmpty == true)
        ? appState.currentUser!.displayName
        : 'User Name';
    final rawAvatar = (appState.currentUser?.avatarUrl ?? '').trim();
    final hasAvatar = rawAvatar.isNotEmpty && !rawAvatar.contains('pravatar.cc');

    final filteredCategories = _searchQuery.isEmpty
        ? _categories
        : _categories.where((cat) {
            final query = _searchQuery.toLowerCase();
            return cat.title.toLowerCase().contains(query) ||
                cat.subtitle.toLowerCase().contains(query);
          }).toList();

    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.cosmicBackground : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: isDark ? AppTheme.cosmicBackground : Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : const Color(0xFF0F172A)),
          onPressed: () {
            if (_isSearching) {
              setState(() {
                _isSearching = false;
                _searchQuery = '';
                _searchController.clear();
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Search settings...',
                  hintStyle: TextStyle(color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8), fontSize: 16),
                  border: InputBorder.none,
                ),
                style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A), fontSize: 16),
              )
            : Text(
                'Settings',
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.3,
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
              size: 22,
            ),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _searchQuery = '';
                  _searchController.clear();
                }
                _isSearching = !_isSearching;
              });
            },
          ),
          const SizedBox(width: 6),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFE2E8F0),
            height: 1,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // Profile Header Card (View your profile)
          if (!_isSearching || 'profile'.contains(_searchQuery.toLowerCase()))
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UserProfileScreen()),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cosmicCardBg : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? AppTheme.cosmicSurfaceElevated : const Color(0xFFE2E8F0),
                        border: Border.all(
                          color: isDark ? AppTheme.cosmicAccentCyan.withValues(alpha: 0.5) : const Color(0xFFE2E8F0),
                          width: 1.5,
                        ),
                      ),
                      child: ClipOval(
                        child: hasAvatar
                            ? Image.network(
                                rawAvatar,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Center(
                                  child: Text(
                                    userName[0].toUpperCase(),
                                    style: TextStyle(
                                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                              )
                            : Center(
                                child: Text(
                                  userName[0].toUpperCase(),
                                  style: TextStyle(
                                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: TextStyle(
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'View your profile',
                            style: TextStyle(
                              color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF64748B),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8),
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),

          // SkayHigh International KYC Status Banner
          if (!_isSearching || 'kyc verification identity'.contains(_searchQuery.toLowerCase()))
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const KycIntroLandingScreen()),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  'Identity Verification (KYC)',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                              if (appState.currentUser?.isVerified == true) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.check_circle, color: Color(0xFF22C55E), size: 14),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            appState.currentUser?.isVerified == true
                                ? 'Safe • Secure • Global (Verified)'
                                : 'Tap to verify Passport, NID & Biometrics',
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: Color(0xFF64748B),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),

          // SkayHigh Appearance / Theme Mode Selector
          if (!_isSearching || 'appearance theme dark light'.contains(_searchQuery.toLowerCase()))
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cosmicCardBg : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: AppTheme.purpleGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.brightness_6_rounded, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Appearance',
                              style: TextStyle(
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Switch between System, Dark & Light UI',
                              style: TextStyle(
                                color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF64748B),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('Auto', style: TextStyle(fontSize: 12))),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light', style: TextStyle(fontSize: 12))),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark', style: TextStyle(fontSize: 12))),
                    ],
                    selected: {appState.themeMode},
                    onSelectionChanged: (modes) {
                      if (modes.isNotEmpty) {
                        appState.setThemeMode(modes.first);
                      }
                    },
                  ),
                ],
              ),
            ),

          // Categories Container
          if (filteredCategories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.search_off, color: Color(0xFF94A3B8), size: 32),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No settings matching "$_searchQuery"',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cosmicCardBg : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredCategories.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  indent: 68,
                  endIndent: 16,
                  color: isDark ? AppTheme.cosmicCardBorder.withValues(alpha: 0.5) : const Color(0xFFF1F5F9),
                ),
                itemBuilder: (context, index) {
                  final cat = filteredCategories[index];
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.vertical(
                        top: index == 0 ? const Radius.circular(16) : Radius.zero,
                        bottom: index == filteredCategories.length - 1 ? const Radius.circular(16) : Radius.zero,
                      ),
                      onTap: () {
                        if (cat.id == 'language_region') {
                          final user = appState.currentUser;
                          showDialog(
                            context: context,
                            builder: (_) => RegionLanguageSelectorDialog(
                              currentSourceLang: user?.preferredSourceLanguage ?? 'bn-BD',
                              currentTargetLang: user?.preferredTargetLanguage ?? 'en-US',
                              onSave: (src, tgt) async {
                                final saved = await appState.updateLanguagesAndRegion(src, tgt);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      saved
                                          ? 'Region & Languages saved ($src → $tgt)'
                                          : 'Language updated locally ($src → $tgt); server sync pending',
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => cat.destination()),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            // Rounded Square Colorful Icon Container
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isDark ? cat.iconBg.withValues(alpha: 0.22) : cat.iconBg,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(cat.icon, color: isDark ? cat.iconBg : Colors.white, size: 21),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cat.title,
                                    style: TextStyle(
                                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    cat.subtitle,
                                    style: TextStyle(
                                      color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF64748B),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8),
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                const SkayHighAppLogo(size: 46, borderRadius: 12),
                const SizedBox(height: 8),
                Text(
                  'SkayHigh',
                  style: TextStyle(
                    color: isDark ? AppTheme.cosmicAccentCyan : const Color(0xFF1E3A8A),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Connect • Share • Grow Globally',
                  style: TextStyle(
                    color: isDark ? AppTheme.textMutedDark : const Color(0xFF64748B),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cosmicBackground : Colors.white,
          border: Border(top: BorderSide(color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFE2E8F0))),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedBottomNavIndex,
          onTap: _onBottomNavTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: isDark ? AppTheme.cosmicBackground : Colors.white,
          selectedItemColor: isDark ? AppTheme.cosmicAccentCyan : const Color(0xFF2563EB),
          unselectedItemColor: isDark ? AppTheme.textMutedDark : const Color(0xFF64748B),
          selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.normal),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.ondemand_video_outlined),
              activeIcon: Icon(Icons.ondemand_video),
              label: 'Video',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              activeIcon: Icon(Icons.people),
              label: 'Friends',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              activeIcon: Icon(Icons.chat_bubble),
              label: 'Messages',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
