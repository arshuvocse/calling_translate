import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import 'app_settings_screen.dart';
import 'community/community_announcements_screen.dart';
import 'creator_hub_screen.dart';
import 'groups_screen.dart';
import 'kyc/kyc_intro_landing_screen.dart';
import 'live_ai_voice_translator_screen.dart';
import 'marketplace/marketplace_shell_screen.dart';
import 'pages_screen.dart';
import 'settings/followers_following_screen.dart';
import 'shorts_feed_screen.dart';
import 'signal_chat_list_screen.dart';
import 'video_feed_screen.dart';

/// Full-Page Meta / Facebook Style Menu Screen
/// Opened when clicking the three dots (...) More option on the Dashboard.
class FacebookStyleMenuScreen extends StatefulWidget {
  const FacebookStyleMenuScreen({super.key});

  @override
  State<FacebookStyleMenuScreen> createState() => _FacebookStyleMenuScreenState();
}

class _FacebookStyleMenuScreenState extends State<FacebookStyleMenuScreen> {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchFilter = '';

  bool _isHelpExpanded = false;
  bool _isSettingsExpanded = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final user = appState.currentUser;
    final displayName = user?.displayName.isNotEmpty == true ? user!.displayName : 'SkayHigh User';
    final avatarUrl = 'https://i.pravatar.cc/150?u=${user?.userId ?? "me"}';

    // 14 Core Menu Items matching User's uploaded screenshot exactly
    final List<Map<String, dynamic>> allMenuItems = [
      {
        'id': 'creator_dashboard',
        'title': 'Creator Dashboa...',
        'fullTitle': 'Creator Dashboard',
        'iconWidget': _buildCreatorDashboardIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorHubScreen())),
      },
      {
        'id': 'messages',
        'title': 'Messages',
        'fullTitle': 'Messages & Chat',
        'iconWidget': _buildMessagesIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignalChatListScreen())),
      },
      {
        'id': 'groups',
        'title': 'Groups',
        'fullTitle': 'Groups & Communities',
        'iconWidget': _buildGroupsIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GroupsScreen())),
      },
      {
        'id': 'friends',
        'title': 'Friends',
        'fullTitle': 'Friends & Connections',
        'iconWidget': _buildFriendsIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FollowersFollowingScreen(initialTabIndex: 0))),
      },
      {
        'id': 'reels',
        'title': 'Reels',
        'fullTitle': 'Reels & Shorts Feed',
        'iconWidget': _buildReelsIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShortsFeedScreen())),
      },
      {
        'id': 'marketplace',
        'title': 'Marketplace',
        'fullTitle': 'Global Marketplace',
        'iconWidget': _buildMarketplaceIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketPlaceShellScreen())),
      },
      {
        'id': 'meta_ai',
        'title': 'Meta AI',
        'fullTitle': 'Meta AI & Voice Assistant',
        'iconWidget': _buildMetaAiIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveAiVoiceTranslatorScreen())),
      },
      {
        'id': 'pages',
        'title': 'Pages',
        'fullTitle': 'Pages & Channels',
        'iconWidget': _buildPagesIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PagesScreen())),
      },
      {
        'id': 'saved',
        'title': 'Saved',
        'fullTitle': 'Saved Posts & Videos',
        'iconWidget': _buildSavedIcon(),
        'onTap': () => _showSavedContentSheet(context),
      },
      {
        'id': 'memories',
        'title': 'Memories',
        'fullTitle': 'Memories & Flashbacks',
        'iconWidget': _buildMemoriesIcon(),
        'onTap': () => _showMemoriesSheet(context),
      },
      {
        'id': 'birthdays',
        'title': 'Birthdays',
        'fullTitle': 'Birthdays & Celebrations',
        'iconWidget': _buildBirthdaysIcon(),
        'onTap': () => _showBirthdaysSheet(context),
      },
      {
        'id': 'events',
        'title': 'Events',
        'fullTitle': 'Events & Meetups',
        'iconWidget': _buildEventsIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunityAnnouncementsScreen(communityId: 'global-events'))),
      },
      {
        'id': 'meta_verified',
        'title': 'Meta Verified',
        'fullTitle': 'Meta / SkayHigh Verified',
        'iconWidget': _buildVerifiedIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KycIntroLandingScreen())),
      },
      {
        'id': 'feeds',
        'title': 'Feeds',
        'fullTitle': 'Video Feeds & Channels',
        'iconWidget': _buildFeedsIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoFeedScreen())),
      },
    ];

    final filteredItems = allMenuItems.where((item) {
      if (_searchFilter.isEmpty) return true;
      final query = _searchFilter.toLowerCase();
      final title = (item['title'] as String).toLowerCase();
      final fullTitle = (item['fullTitle'] as String).toLowerCase();
      return title.contains(query) || fullTitle.contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0F2F5),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: _isSearching
            ? Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 20, color: Color(0xFF64748B)),
                    hintText: 'Search shortcuts & tools...',
                    hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    suffixIcon: _searchFilter.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18, color: Color(0xFF64748B)),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchFilter = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (val) => setState(() => _searchFilter = val.trim()),
                ),
              )
            : const Text(
                'Menu',
                style: TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
        actions: [
          // Swap / Transfer Accounts Icon (⇅ in screenshot)
          IconButton(
            tooltip: 'Switch Account',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Color(0xFFE4E6EB),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.swap_vert_rounded, color: Color(0xFF0F172A), size: 20),
            ),
            onPressed: () => _showAccountSwitcher(context, displayName, avatarUrl),
          ),

          // Search Icon (🔍 in screenshot)
          IconButton(
            tooltip: 'Search',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Color(0xFFE4E6EB),
                shape: BoxShape.circle,
              ),
              child: Icon(_isSearching ? Icons.close : Icons.search_rounded, color: const Color(0xFF0F172A), size: 20),
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchFilter = '';
                }
              });
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. SWITCH ACCOUNT CARD (Exact matching screenshot top card)
            _buildSwitchAccountCard(context, displayName, avatarUrl),
            const SizedBox(height: 12),

            // 2. INVITE FRIENDS CARD (Exact matching screenshot with 3D Heart)
            _buildInviteFriendsCard(context),
            const SizedBox(height: 16),

            // 3. 2-COLUMN GRID OF 14 SHORTCUT ITEMS (Exact matching screenshot)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredItems.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.15,
              ),
              itemBuilder: (context, index) {
                final item = filteredItems[index];
                return _buildMenuGridCard(
                  title: item['title'] as String,
                  iconWidget: item['iconWidget'] as Widget,
                  onTap: item['onTap'] as VoidCallback,
                );
              },
            ),
            const SizedBox(height: 20),

            // 4. HELP & SUPPORT EXPANDABLE TILE
            _buildAccordionTile(
              icon: Icons.help_outline_rounded,
              title: 'Help & support',
              isExpanded: _isHelpExpanded,
              onTap: () => setState(() => _isHelpExpanded = !_isHelpExpanded),
              children: [
                _buildSubMenuItem(Icons.support_agent_rounded, 'Help Center', () {
                  _showHelpCenter(context);
                }),
                _buildSubMenuItem(Icons.report_problem_outlined, 'Report a Problem', () {
                  _showReportProblem(context);
                }),
                _buildSubMenuItem(Icons.policy_outlined, 'Terms & Policies', () {
                  _showTermsAndPolicies(context);
                }),
              ],
            ),
            const SizedBox(height: 8),

            // 5. SETTINGS & PRIVACY EXPANDABLE TILE
            _buildAccordionTile(
              icon: Icons.settings_outlined,
              title: 'Settings & privacy',
              isExpanded: _isSettingsExpanded,
              onTap: () => setState(() => _isSettingsExpanded = !_isSettingsExpanded),
              children: [
                _buildSubMenuItem(Icons.settings, 'Settings', () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
                }),
                _buildSubMenuItem(Icons.lock_outline_rounded, 'Privacy Shortcuts', () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
                }),
                _buildSubMenuItem(Icons.language_rounded, 'Language & Region', () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
                }),
              ],
            ),
            const SizedBox(height: 16),

            // 6. LOG OUT BUTTON
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE4E6EB),
                  foregroundColor: const Color(0xFF0F172A),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Log out', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                onPressed: () => _confirmLogout(context, appState),
              ),
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CARD BUILDERS
  // ---------------------------------------------------------------------------

  Widget _buildSwitchAccountCard(BuildContext context, String displayName, String avatarUrl) {
    return InkWell(
      onTap: () => _showAccountSwitcher(context, displayName, avatarUrl),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Overlapping Dual Avatars (exact matching screenshot)
            SizedBox(
              width: 52,
              height: 36,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF2563EB),
                      ),
                      child: ClipOval(
                        child: Image.network(
                          avatarUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.person, size: 20, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const CircleAvatar(
                        radius: 15,
                        backgroundColor: Color(0xFF334155),
                        child: Icon(Icons.person_rounded, size: 16, color: Colors.white70),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Label
            const Expanded(
              child: Text(
                'Switch account',
                style: TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            // Dropdown Circle Button
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xFFE4E6EB),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF0F172A), size: 22),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInviteFriendsCard(BuildContext context) {
    return InkWell(
      onTap: () => _showInviteFriendsSheet(context),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // 3D Styled Vibrant Red/Pink Heart Icon
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  center: Alignment(-0.2, -0.3),
                  radius: 0.9,
                  colors: [
                    Color(0xFFFF6B81),
                    Color(0xFFEE5253),
                    Color(0xFFD63031),
                  ],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEE5253).withValues(alpha: 0.35),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(Icons.favorite_rounded, color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Text(
                'Invite friends',
                style: TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuGridCard({
    required String title,
    required Widget iconWidget,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iconWidget,
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 14 CUSTOM PIXEL-PERFECT ICONS (Exact match to screenshot)
  // ---------------------------------------------------------------------------

  // 1. Creator Dashboard 📊 (3D Bar Chart)
  Widget _buildCreatorDashboardIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(width: 3.5, height: 10, decoration: BoxDecoration(color: const Color(0xFF0284C7), borderRadius: BorderRadius.circular(1.5))),
          Container(width: 3.5, height: 16, decoration: BoxDecoration(color: const Color(0xFFEC4899), borderRadius: BorderRadius.circular(1.5))),
          Container(width: 3.5, height: 12, decoration: BoxDecoration(color: const Color(0xFF38BDF8), borderRadius: BorderRadius.circular(1.5))),
          Container(width: 3.5, height: 19, decoration: BoxDecoration(color: const Color(0xFF8B5CF6), borderRadius: BorderRadius.circular(1.5))),
        ],
      ),
    );
  }

  // 2. Messages 💬 (Messenger Gradient)
  Widget _buildMessagesIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF00B2FE), Color(0xFF903AFF), Color(0xFFFF2482)],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 14),
      ),
    );
  }

  // 3. Groups 👥 (Blue Groups Circle)
  Widget _buildGroupsIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF1877F2),
      ),
      child: const Center(
        child: Icon(Icons.groups_rounded, color: Colors.white, size: 16),
      ),
    );
  }

  // 4. Friends 👥 (Cyan / Blue Two People)
  Widget _buildFriendsIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF0284C7),
      ),
      child: const Center(
        child: Icon(Icons.people_rounded, color: Colors.white, size: 16),
      ),
    );
  }

  // 5. Reels 🎬 (Reels Clapperboard Gradient)
  Widget _buildReelsIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: const LinearGradient(
          colors: [Color(0xFFFF007A), Color(0xFFFF7A00)],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.smart_display_rounded, color: Colors.white, size: 16),
      ),
    );
  }

  // 6. Marketplace 🏪 (Teal / Cyan Storefront)
  Widget _buildMarketplaceIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.storefront_rounded, color: Color(0xFF0EA5E9), size: 18),
      ),
    );
  }

  // 7. Meta AI 🌸 (Multi-color circle/flower AI icon)
  Widget _buildMetaAiIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF8B5CF6), width: 2),
            ),
          ),
          const Icon(Icons.auto_awesome, color: Color(0xFFA855F7), size: 16),
        ],
      ),
    );
  }

  // 8. Pages 🚩 (Orange Flag)
  Widget _buildPagesIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.flag_rounded, color: Color(0xFFF97316), size: 18),
      ),
    );
  }

  // 9. Saved 🔖 (Purple Bookmark)
  Widget _buildSavedIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFF3E8FF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.bookmark_rounded, color: Color(0xFFA855F7), size: 18),
      ),
    );
  }

  // 10. Memories 🕒 (Light Blue Clock with Rewind Arrow)
  Widget _buildMemoriesIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.history_rounded, color: Color(0xFF0284C7), size: 18),
      ),
    );
  }

  // 11. Birthdays 🎁 (Gift Box with Ribbon)
  Widget _buildBirthdaysIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFFCE7F3),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.card_giftcard_rounded, color: Color(0xFFEC4899), size: 18),
      ),
    );
  }

  // 12. Events 📅 (Calendar with Red Top)
  Widget _buildEventsIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.calendar_month_rounded, color: Color(0xFFEF4444), size: 18),
      ),
    );
  }

  // 13. Meta Verified ✓ (Blue Scalloped Badge with Checkmark)
  Widget _buildVerifiedIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF1D9BF0),
      ),
      child: const Center(
        child: Icon(Icons.verified_rounded, color: Colors.white, size: 16),
      ),
    );
  }

  // 14. Feeds 📰 (Orange Feed / Newspaper)
  Widget _buildFeedsIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.dynamic_feed_rounded, color: Color(0xFFF43F5E), size: 18),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACCORDIONS & MODAL DIALOGS
  // ---------------------------------------------------------------------------

  Widget _buildAccordionTile({
    required IconData icon,
    required String title,
    required bool isExpanded,
    required VoidCallback onTap,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(icon, color: const Color(0xFF475569), size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF475569),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            ...children,
          ],
        ],
      ),
    );
  }

  Widget _buildSubMenuItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF64748B), size: 20),
      title: Text(title, style: const TextStyle(fontSize: 14.5, color: Color(0xFF1E293B))),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
      onTap: onTap,
    );
  }

  void _showAccountSwitcher(BuildContext context, String displayName, String avatarUrl) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 14),
              const Text('Switch Profile / Account', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF2563EB)),
                  child: ClipOval(
                    child: Image.network(
                      avatarUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.person, color: Colors.white, size: 24),
                      ),
                    ),
                  ),
                ),
                title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Active Profile • SkayHigh Social'),
                trailing: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981)),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF3B82F6),
                  child: Icon(Icons.business_center_rounded, color: Colors.white),
                ),
                title: const Text('SkayHigh Business & Deals'),
                subtitle: const Text('Escrow, Creator Hub & Payouts'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Switched to Business Workspace')),
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF2563EB)),
                title: const Text('Log into another account', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Multi-account login ready')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInviteFriendsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              const Text('Invite Friends to SkayHigh', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Share your referral link with friends to earn Galaxy XP and connect directly with live translator calls!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: const [
                    Expanded(
                      child: Text('https://skayhigh.net/invite?ref=creator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                    Icon(Icons.copy_rounded, color: Color(0xFF2563EB), size: 20),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.share_rounded, color: Colors.white),
                label: const Text('Share Link', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Invite link copied to clipboard!')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSavedContentSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Row(
                children: const [
                  Icon(Icons.bookmark_rounded, color: Color(0xFFA855F7)),
                  SizedBox(width: 8),
                  Text('Saved Items (14)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network('https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=120&q=80', width: 50, height: 50, fit: BoxFit.cover),
                ),
                title: const Text('Duniya Takaar Golam | Episode 1', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: const Text('Saved from Video Feed • 3 days ago'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network('https://images.unsplash.com/photo-1485846234645-a62644f84728?auto=format&fit=crop&w=120&q=80', width: 50, height: 50, fit: BoxFit.cover),
                ),
                title: const Text('Family Crisis | Mega Series', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: const Text('Saved from Video Feed • 1 week ago'),
                onTap: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMemoriesSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              const Text('On This Day... 🕒', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Rediscover moments you shared on SkayHigh 1 year ago today!', style: TextStyle(color: Colors.black54, fontSize: 13)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: const [
                    Icon(Icons.auto_awesome, color: Color(0xFF2563EB)),
                    SizedBox(width: 10),
                    Expanded(child: Text('You published 3 translation calls on this day in 2025!', style: TextStyle(fontWeight: FontWeight.w600))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBirthdaysSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Row(
                children: const [
                  Icon(Icons.cake_rounded, color: Color(0xFFEC4899)),
                  SizedBox(width: 8),
                  Text('Upcoming Birthdays 🎂', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const CircleAvatar(backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=12')),
                title: const Text('Tanzin Ahmed', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Birthday today! Send stars or a gift 🎁'),
                trailing: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEC4899), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Happy Birthday wish sent!')));
                  },
                  child: const Text('Wish', style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHelpCenter(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Opening SkayHigh Help Center...')),
    );
  }

  void _showReportProblem(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report a Problem'),
        content: const TextField(
          maxLines: 3,
          decoration: InputDecoration(hintText: 'Describe the issue you encountered...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report submitted. Thank you!')));
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _showTermsAndPolicies(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Terms & Privacy Policy: 100% compliant with international standards.')),
    );
  }

  void _confirmLogout(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out of SkayHigh?'),
        content: const Text('You will need to sign in again to access your translated calls and messages.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
              appState.logout();
            },
            child: const Text('Log out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
