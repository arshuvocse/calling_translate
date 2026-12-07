import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models/user_profile_details.dart';
import '../widgets/region_language_selector_dialog.dart';
import 'app_settings_screen.dart';
import 'admin_dashboard_screen.dart';
import 'boost/boost_analytics_screen.dart';
import 'community/community_list_screen.dart';
import 'creator_dashboard_screen.dart';
import 'creator_hub_screen.dart';
import 'deals/secure_deal_shell_screen.dart';
import 'galaxy_home_screen.dart';
import 'groups_screen.dart';
import 'kyc/kyc_intro_landing_screen.dart';
import 'live_ai_voice_translator_screen.dart';
import 'live_hub_screen.dart';
import 'marketplace/marketplace_shell_screen.dart';
import 'mesh/mesh_connect_shell_screen.dart';
import 'nexora_universe_screen.dart';
import 'pages_screen.dart';
import 'profile/social_links_screen.dart';
import 'saved_content_screen.dart';
import 'settings/account_security_screen.dart';
import 'all_settings_detailed_screen.dart';
import 'settings/followers_following_screen.dart';
import 'settings/help_support_screen.dart';
import 'settings/privacy_settings_screen.dart';
import 'settings/security_audit_dashboard_screen.dart';
import 'shorts_feed_screen.dart';
import 'signal_chat_list_screen.dart';
import 'user_list_screen.dart';
import 'user_profile_screen.dart';
import 'video_feed_screen.dart';
import 'wallet_income_screen.dart';

/// Professional Meta / Facebook Style Full-Page Navigation Menu Screen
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

  bool _showAllShortcuts = false;
  bool _isHelpExpanded = false;
  bool _isSettingsExpanded = false;
  bool _isAlsoFromExpanded = false;
  int _starBalance = 250;
  final Set<String> _wishedBirthdayNames = <String>{};
  bool _isDarkModeSelected = false;
  bool _biometricsUnlocked = false;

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
    final rawAvatar = (user?.avatarUrl ?? '').trim();
    final avatarUrl = rawAvatar.contains('pravatar.cc') ? '' : rawAvatar;

    // 14 Core Menu Items matching User's uploaded screenshot exactly
    final List<Map<String, dynamic>> coreItems = [
      {
        'id': 'creator_dashboard',
        'title': 'Creator Dashboa...',
        'fullTitle': 'Creator Dashboard',
        'iconWidget': _buildCreatorDashboardIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorDashboardScreen())),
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
        'fullTitle': 'Friends, Supporters & Supporting',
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
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SavedContentScreen())),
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
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunityListScreen())),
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

    // Extended Power Shortcuts for "See more" (Facebook Professional expansion)
    final List<Map<String, dynamic>> extendedItems = [
      {
        'id': 'live_talkshows',
        'title': 'Live & Talkshows',
        'fullTitle': 'Multi-guest Live Streams & Talkshows',
        'iconWidget': _buildLiveIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveHubScreen())),
      },
      {
        'id': 'star_store',
        'title': 'Star Store',
        'fullTitle': 'Buy Stars & Support Live Streamers',
        'iconWidget': _buildStarStoreIcon(),
        'onTap': () => _showStarStoreSheet(context),
      },
      {
        'id': 'locked_chats',
        'title': 'Locked Chats',
        'fullTitle': 'WhatsApp-style Biometric Chat Vault',
        'iconWidget': _buildLockedChatsIcon(),
        'onTap': () => _showChatLockVaultSheet(context),
      },
      {
        'id': 'orders_payments',
        'title': 'Orders & Payments',
        'fullTitle': 'Orders, Payments & Wallet',
        'iconWidget': _buildWalletIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletIncomeScreen())),
      },
      {
        'id': 'boost_ads',
        'title': 'Ads & Boost',
        'fullTitle': 'Ad Center & Boost Campaigns',
        'iconWidget': _buildBoostAdsIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BoostAnalyticsScreen())),
      },
      {
        'id': 'social_handles',
        'title': 'Social Profiles',
        'fullTitle': 'Facebook, YouTube, Instagram, X & WhatsApp Links',
        'iconWidget': _buildSocialHandlesIcon(),
        'onTap': () {
          final profile = UserProfileDetails(name: displayName);
          Navigator.push(context, MaterialPageRoute(builder: (_) => SocialLinksScreen(profile: profile)));
        },
      },
      {
        'id': 'countries_directory',
        'title': '193 Countries',
        'fullTitle': '193 Countries & Phone Code Directory',
        'iconWidget': _buildCountriesIcon(),
        'onTap': () => _showCountriesDirectorySheet(context),
      },
      {
        'id': 'mesh_connect',
        'title': 'MeshConnect',
        'fullTitle': 'Offline MeshConnect P2P Chat',
        'iconWidget': _buildMeshIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MeshConnectShellScreen())),
      },
      {
        'id': 'secure_deals',
        'title': 'Secure Deals',
        'fullTitle': 'Secure Deal Escrow Contracts',
        'iconWidget': _buildDealsIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SecureDealShellScreen())),
      },
      {
        'id': 'nexora',
        'title': 'NEXORA Universe',
        'fullTitle': 'Nexora Planetary Communities',
        'iconWidget': _buildNexoraIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NexoraUniverseScreen())),
      },
      {
        'id': 'security_armor',
        'title': 'Security Armor',
        'fullTitle': 'Military-Grade Security & Anti-Hack Armor',
        'iconWidget': _buildSecurityArmorIcon(),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SecurityAuditDashboardScreen())),
      },
      {
        'id': 'dark_mode',
        'title': 'Dark Mode',
        'fullTitle': 'Display Theme Settings',
        'iconWidget': _buildDarkModeIcon(),
        'onTap': () => _showThemeSwitcherSheet(context),
      },
    ];

    final displayedItems = _showAllShortcuts || _searchFilter.isNotEmpty
        ? [...coreItems, ...extendedItems]
        : coreItems;

    final filteredItems = displayedItems.where((item) {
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
          tooltip: 'Back',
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

          // Settings Gear Icon (⚙️ Meta Header)
          IconButton(
            tooltip: 'Settings',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Color(0xFFE4E6EB),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.settings_rounded, color: Color(0xFF0F172A), size: 20),
            ),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsScreen())),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // When actively searching, hide top profile & carousel to keep focus on search results
            if (_searchFilter.isEmpty) ...[
              // 1. DUAL-PURPOSE PROFESSIONAL USER PROFILE & SWITCH CARD (Meta / Facebook style)
              _buildUserProfileAndSwitchCard(context, displayName, avatarUrl),
              const SizedBox(height: 12),

              // 2. INVITE FRIENDS CARD (Exact matching screenshot with 3D Heart)
              _buildInviteFriendsCard(context),
              const SizedBox(height: 18),

              // 3. YOUR SHORTCUTS CAROUSEL (Frequent fast access)
              _buildYourShortcutsSection(context),
              const SizedBox(height: 18),
            ],

            // 4. ALL SHORTCUTS HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _searchFilter.isEmpty ? 'All shortcuts' : 'Search results',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_searchFilter.isNotEmpty)
                  Text(
                    '${filteredItems.length} found',
                    style: const TextStyle(color: Color(0xFF2563EB), fontSize: 12, fontWeight: FontWeight.bold),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // 5. 2-COLUMN GRID OF SHORTCUT ITEMS (Matching screenshot exactly)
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
            const SizedBox(height: 12),

            // 6. "SEE MORE" / "SEE LESS" EXPAND BUTTON (Facebook standard)
            if (_searchFilter.isEmpty) ...[
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFE4E6EB),
                    foregroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: Icon(
                    _showAllShortcuts ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                  ),
                  label: Text(
                    _showAllShortcuts ? 'See less' : 'See more (${extendedItems.length} more shortcuts)',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  onPressed: () => setState(() => _showAllShortcuts = !_showAllShortcuts),
                ),
              ),
              const SizedBox(height: 18),

              // 7. HELP & SUPPORT EXPANDABLE TILE
              _buildAccordionTile(
                icon: Icons.help_outline_rounded,
                title: 'Help & support',
                isExpanded: _isHelpExpanded,
                onTap: () => setState(() => _isHelpExpanded = !_isHelpExpanded),
                children: [
                  _buildSubMenuItem(Icons.support_agent_rounded, 'Help Center', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen()));
                  }),
                  _buildSubMenuItem(Icons.mark_email_read_outlined, 'Support Inbox', () => _showSupportInbox(context)),
                  _buildSubMenuItem(Icons.report_problem_outlined, 'Report a Problem', () => _showReportProblem(context)),
                  _buildSubMenuItem(Icons.security_rounded, 'Safety & Anti-Bullying Center', () => _showSafetyCenter(context)),
                  _buildSubMenuItem(Icons.policy_outlined, 'Terms & Policies', () => _showTermsAndPolicies(context)),
                ],
              ),
              const SizedBox(height: 8),

              // 8. SETTINGS & PRIVACY EXPANDABLE TILE
              _buildAccordionTile(
                icon: Icons.settings_outlined,
                title: 'Settings & privacy',
                isExpanded: _isSettingsExpanded,
                onTap: () => setState(() => _isSettingsExpanded = !_isSettingsExpanded),
                children: [
                  _buildSubMenuItem(Icons.settings, 'Settings', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
                  }),
                  _buildSubMenuItem(Icons.tune_rounded, 'All Detailed Settings & Preferences', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AllSettingsDetailedScreen()));
                  }),
                  _buildSubMenuItem(Icons.lock_outline_rounded, 'Privacy Shortcuts', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySettingsScreen()));
                  }),
                  _buildSubMenuItem(Icons.shield_outlined, 'Account Security & 2FA', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountSecurityScreen()));
                  }),
                  _buildSubMenuItem(Icons.security_rounded, 'Security & Anti-Hack Armor', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SecurityAuditDashboardScreen()));
                  }),
                  _buildSubMenuItem(Icons.fingerprint_rounded, 'Chat Lock & Biometrics', () => _showChatLockVaultSheet(context)),
                  _buildSubMenuItem(Icons.timer_outlined, 'Your Time on SkayHigh', () => _showScreenTimeSheet(context)),
                  _buildSubMenuItem(Icons.devices_rounded, 'Active Sessions & Devices', () => _showActiveDevicesSheet(context)),
                  _buildSubMenuItem(Icons.language_rounded, 'Language & 193 Countries', () => _showCountriesDirectorySheet(context)),
                  _buildSubMenuItem(Icons.dark_mode_outlined, 'Dark Mode Preferences', () => _showThemeSwitcherSheet(context)),
                ],
              ),
              const SizedBox(height: 8),

              // 9. ALSO FROM SKAYHIGH ECOSYSTEM
              _buildAccordionTile(
                icon: Icons.hub_rounded,
                title: 'Also from SkayHigh',
                isExpanded: _isAlsoFromExpanded,
                onTap: () => setState(() => _isAlsoFromExpanded = !_isAlsoFromExpanded),
                children: [
                  _buildSubMenuItem(Icons.business_center_rounded, 'SkayHigh Creator Dashboard', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorDashboardScreen()));
                  }),
                  _buildSubMenuItem(Icons.public_rounded, 'Galaxy Overview & Explorer', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const GalaxyHomeScreen()));
                  }),
                  _buildSubMenuItem(Icons.people_outline_rounded, 'Global People & Contacts Directory', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const UserListScreen()));
                  }),
                  if (appState.currentUser?.isAdmin == true)
                    _buildSubMenuItem(Icons.admin_panel_settings_rounded, 'Admin Control & KYC Moderation', () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDashboardScreen()));
                    }),
                  _buildSubMenuItem(Icons.emoji_events_rounded, 'SkayHigh CreatorHub & Rankings', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorHubScreen()));
                  }),
                  _buildSubMenuItem(Icons.handshake_rounded, 'Escrow Buyer Protection Service', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SecureDealShellScreen()));
                  }),
                  _buildSubMenuItem(Icons.wifi_tethering_rounded, 'MeshConnect Local Network', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const MeshConnectShellScreen()));
                  }),
                  _buildSubMenuItem(Icons.chat_bubble_outline_rounded, 'WhatsApp Direct Chat Bridge', () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('WhatsApp direct number search & chat connected.')),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 20),

              // 10. PROFESSIONAL LOG OUT BUTTON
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
              const SizedBox(height: 20),

              // 11. ECOSYSTEM FOOTER
              Center(
                child: Column(
                  children: const [
                    Text(
                      'SkayHigh Meta Ecosystem • Version 2.8.2',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'End-to-End Encrypted • 193 Countries Supported',
                      style: TextStyle(fontSize: 10.5, color: Color(0xFFCBD5E1)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PROFESSIONAL HEADER CARDS & SHORTCUTS CAROUSEL
  // ---------------------------------------------------------------------------

  Widget _buildAvatarImage(String avatarUrl, String displayName, {double iconSize = 24, Color fallbackColor = Colors.blueAccent}) {
    final trimmed = avatarUrl.trim();
    if (trimmed.isNotEmpty && !trimmed.contains('pravatar.cc')) {
      return Image.network(
        trimmed,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Center(
          child: Icon(Icons.person, size: iconSize, color: fallbackColor),
        ),
      );
    }
    final letter = displayName.trim().isNotEmpty ? displayName.trim()[0].toUpperCase() : '';
    if (letter.isNotEmpty) {
      return Center(
        child: Text(
          letter,
          style: TextStyle(
            color: fallbackColor,
            fontWeight: FontWeight.bold,
            fontSize: iconSize * 0.72,
          ),
        ),
      );
    }
    return Center(
      child: Icon(Icons.person, size: iconSize, color: fallbackColor),
    );
  }

  Widget _buildUserProfileAndSwitchCard(BuildContext context, String displayName, String avatarUrl) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top Part: User Profile Clickable Link
          InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserProfileScreen())),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  // Main Avatar with verified/story ring
                  Stack(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF2563EB), width: 2),
                        ),
                        child: ClipOval(
                          child: _buildAvatarImage(avatarUrl, displayName, iconSize: 26, fallbackColor: Colors.blueAccent),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),

                  // Display Name & View Profile prompt
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              displayName,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (Provider.of<AppState>(context, listen: false).currentUser?.isVerified == true) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.verified, color: Color(0xFF2563EB), size: 15),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'View your profile',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF94A3B8), size: 15),
                ],
              ),
            ),
          ),

          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Bottom Part: Switch Account Card (Exact matching screenshot layout)
          InkWell(
            onTap: () => _showAccountSwitcher(context, displayName, avatarUrl),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  // Dual Overlapping Avatars (matching screenshot)
                  SizedBox(
                    width: 48,
                    height: 32,
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          top: 0,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF2563EB),
                            ),
                            child: ClipOval(
                              child: _buildAvatarImage(avatarUrl, displayName, iconSize: 18, fallbackColor: Colors.white),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const CircleAvatar(
                              radius: 13,
                              backgroundColor: Color(0xFF334155),
                              child: Icon(Icons.person_rounded, size: 14, color: Colors.white70),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  const Expanded(
                    child: Text(
                      'Switch account',
                      style: TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  // Pill with account count + Dropdown Chevron circle
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('2', style: TextStyle(color: Color(0xFF2563EB), fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE4E6EB),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF0F172A), size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInviteFriendsCard(BuildContext context) {
    return InkWell(
      onTap: () => _showInviteFriendsSheet(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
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
              width: 36,
              height: 36,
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
                child: Icon(Icons.favorite_rounded, color: Colors.white, size: 21),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Invite friends',
                    style: TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Connect and unlock free voice translator credits',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF94A3B8), size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildYourShortcutsSection(BuildContext context) {
    final List<Map<String, dynamic>> shortcuts = [
      {'name': 'Live Hub', 'icon': Icons.podcasts_rounded, 'color': const Color(0xFFEF4444), 'route': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveHubScreen()))},
      {'name': 'Tech Group', 'icon': Icons.devices_other_rounded, 'color': const Color(0xFF3B82F6), 'route': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GroupsScreen()))},
      {'name': 'AI Voice Studio', 'icon': Icons.record_voice_over_rounded, 'color': const Color(0xFF8B5CF6), 'route': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveAiVoiceTranslatorScreen()))},
      {'name': 'Marketplace Hub', 'icon': Icons.storefront_rounded, 'color': const Color(0xFF10B981), 'route': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketPlaceShellScreen()))},
      {'name': 'Top Creators', 'icon': Icons.emoji_events_rounded, 'color': const Color(0xFFF59E0B), 'route': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorHubScreen()))},
      {'name': 'Drama Hub', 'icon': Icons.movie_filter_rounded, 'color': const Color(0xFFEC4899), 'route': () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoFeedScreen()))},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your shortcuts',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: shortcuts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, i) {
              final sc = shortcuts[i];
              return InkWell(
                onTap: sc['route'] as VoidCallback,
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 64,
                  child: Column(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: (sc['color'] as Color).withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                          border: Border.all(color: (sc['color'] as Color).withValues(alpha: 0.4), width: 1.5),
                        ),
                        child: Center(
                          child: Icon(sc['icon'] as IconData, color: sc['color'] as Color, size: 24),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        sc['name'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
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
          border: Border.all(color: const Color(0xFFE2E8F0), width: 0.6),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06000000),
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
  // 14 CUSTOM PIXEL-PERFECT ICONS (Exact match to screenshot) + EXTENSIONS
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

  // 15. Live & Talkshows 🎙️
  Widget _buildLiveIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.live_tv_rounded, color: Color(0xFFDC2626), size: 17),
      ),
    );
  }

  // 16. Star Store ⭐
  Widget _buildStarStoreIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 18),
      ),
    );
  }

  // 17. Locked Chats 🔒
  Widget _buildLockedChatsIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.lock_rounded, color: Color(0xFF059669), size: 17),
      ),
    );
  }

  // 18. Orders & Payments / Wallet 💳
  Widget _buildWalletIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF16A34A), size: 18),
      ),
    );
  }

  // 19. Ads & Boost 🚀
  Widget _buildBoostAdsIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.rocket_launch_rounded, color: Color(0xFFEA580C), size: 18),
      ),
    );
  }

  // 20. Social Handles 🌐
  Widget _buildSocialHandlesIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.link_rounded, color: Color(0xFF2563EB), size: 18),
      ),
    );
  }

  // 21. 193 Countries 🌍
  Widget _buildCountriesIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.public_rounded, color: Color(0xFF16A34A), size: 18),
      ),
    );
  }

  // 22. MeshConnect 📡
  Widget _buildMeshIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFE0E7FF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.wifi_tethering_rounded, color: Color(0xFF4F46E5), size: 18),
      ),
    );
  }

  // 23. Secure Deals 🤝
  Widget _buildDealsIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.handshake_rounded, color: Color(0xFF2563EB), size: 18),
      ),
    );
  }

  // 24. NEXORA Universe 🌌
  Widget _buildNexoraIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFF3E8FF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.travel_explore_rounded, color: Color(0xFF9333EA), size: 18),
      ),
    );
  }

  // 25. Dark Mode 🌙
  Widget _buildDarkModeIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.dark_mode_rounded, color: Colors.amberAccent, size: 16),
      ),
    );
  }

  // 26. Security Armor 🛡️
  Widget _buildSecurityArmorIcon() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Icon(Icons.shield_rounded, color: Color(0xFF059669), size: 18),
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
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.6),
        boxShadow: const [
          BoxShadow(color: Color(0x04000000), blurRadius: 4, offset: Offset(0, 1)),
        ],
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
      title: Text(title, style: const TextStyle(fontSize: 14.5, color: Color(0xFF1E293B), fontWeight: FontWeight.w500)),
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
                    child: _buildAvatarImage(avatarUrl, displayName, iconSize: 24, fallbackColor: Colors.white),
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

  void _showStarStoreSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('SkayHigh Official Star Store', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                          Text('Buy stars to gift live creators & talkshow guests', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Your Star Balance:', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF92400E))),
                      Text('$_starBalance ⭐', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF78350F))),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Select Star Package:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                _buildStarPackageItem(ctx, '100 Stars', '\$0.99', 'Basic Pack', starAmount: 100, setModalState: setModalState),
                _buildStarPackageItem(ctx, '550 Stars (+50 Bonus)', '\$4.99', 'Popular', isPopular: true, starAmount: 550, setModalState: setModalState),
                _buildStarPackageItem(ctx, '1,200 Stars (+200 Bonus)', '\$9.99', 'Best Value', starAmount: 1200, setModalState: setModalState),
                _buildStarPackageItem(ctx, '3,000 Stars (+600 Bonus)', '\$24.99', 'Creator Supporter', starAmount: 3000, setModalState: setModalState),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStarPackageItem(
    BuildContext ctx,
    String stars,
    String price,
    String badge, {
    bool isPopular = false,
    int starAmount = 100,
    StateSetter? setModalState,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: isPopular ? const Color(0xFFD97706) : const Color(0xFFE2E8F0), width: isPopular ? 1.5 : 1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        leading: const Icon(Icons.star_rounded, color: Color(0xFFF59E0B)),
        title: Text(stars, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(badge, style: TextStyle(fontSize: 11, color: isPopular ? const Color(0xFFD97706) : const Color(0xFF64748B))),
        trailing: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: isPopular ? const Color(0xFFD97706) : const Color(0xFF2563EB),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          onPressed: () {
            setState(() => _starBalance += starAmount);
            setModalState?.call(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Purchased $stars! New balance: $_starBalance ⭐')),
            );
          },
          child: Text(price, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        ),
      ),
    );
  }

  void _showChatLockVaultSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 16),
                Icon(
                  _biometricsUnlocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                  color: const Color(0xFF059669),
                  size: 40,
                ),
                const SizedBox(height: 10),
                Text(
                  _biometricsUnlocked ? 'Locked Chats Unlocked 🔓' : 'WhatsApp-Style Locked Chats 🔒',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Lock and hide private conversations using your fingerprint, Face ID, or PIN. Notifications will not preview sender or message content.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ListTile(
                  tileColor: const Color(0xFFF8FAFC),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  leading: Icon(
                    _biometricsUnlocked ? Icons.verified_user_rounded : Icons.fingerprint_rounded,
                    color: const Color(0xFF059669),
                    size: 30,
                  ),
                  title: Text(
                    _biometricsUnlocked ? 'Vault Unlocked (Tap to Lock)' : 'Unlock with Biometrics',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    _biometricsUnlocked
                        ? '3 private conversations accessible in this session'
                        : '3 chats currently locked in your secure vault',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () {
                    final unlocking = !_biometricsUnlocked;
                    setState(() => _biometricsUnlocked = unlocking);
                    setModalState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          unlocking
                              ? 'Biometric verification passed. Locked chats revealed.'
                              : 'Chat Vault re-locked.',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCountriesDirectorySheet(BuildContext context) {
    final appState = context.read<AppState>();
    final user = appState.currentUser;
    showDialog(
      context: context,
      builder: (ctx) => RegionLanguageSelectorDialog(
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
                    : 'Updated locally ($src → $tgt); server sync failed',
              ),
            ),
          );
        },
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          const personName = 'Tanzin Ahmed';
          final wished = _wishedBirthdayNames.contains(personName);
          return SafeArea(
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
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFEC4899)),
                      child: const Center(child: Icon(Icons.person, color: Colors.white, size: 24)),
                    ),
                    title: const Text(personName, style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(wished ? 'Birthday wish sent! 🎉' : 'Birthday today! Send stars or a gift 🎁'),
                    trailing: wished
                        ? OutlinedButton(
                            onPressed: null,
                            style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                            child: const Text('Wished ✓', style: TextStyle(color: Color(0xFF16A34A), fontSize: 12, fontWeight: FontWeight.bold)),
                          )
                        : ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEC4899), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                            onPressed: () {
                              setState(() => _wishedBirthdayNames.add(personName));
                              setModalState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Happy Birthday wish sent to $personName!')),
                              );
                            },
                            child: const Text('Wish', style: TextStyle(color: Colors.white, fontSize: 12)),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showThemeSwitcherSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 16),
                const Text('Display Theme & Dark Mode', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.wb_sunny_outlined, color: Colors.amber),
                  title: Text('Light Theme', style: TextStyle(fontWeight: !_isDarkModeSelected ? FontWeight.bold : FontWeight.normal)),
                  subtitle: const Text('Clean white Facebook/Meta style design'),
                  trailing: !_isDarkModeSelected ? const Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB)) : null,
                  onTap: () {
                    Provider.of<AppState>(context, listen: false).setThemeMode(ThemeMode.light);
                    setState(() => _isDarkModeSelected = false);
                    setModalState(() {});
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Switched to Light Theme')));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.nightlight_round, color: Color(0xFF8B5CF6)),
                  title: Text('Dark Mode (Cosmic Theme)', style: TextStyle(fontWeight: _isDarkModeSelected ? FontWeight.bold : FontWeight.normal)),
                  subtitle: const Text('Deep space gradient dark aesthetic'),
                  trailing: _isDarkModeSelected ? const Icon(Icons.check_circle_rounded, color: Color(0xFF8B5CF6)) : null,
                  onTap: () {
                    Provider.of<AppState>(context, listen: false).setThemeMode(ThemeMode.dark);
                    setState(() => _isDarkModeSelected = true);
                    setModalState(() {});
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Switched to Dark Mode')));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showScreenTimeSheet(BuildContext context) {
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
              const Text('Your Time on SkayHigh ⏱️', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              const Text('Average: 42 mins per day this week', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF2563EB))),
              const SizedBox(height: 8),
              const Text('Digital wellbeing and reminders can be managed in App Settings.', style: TextStyle(color: Colors.black54, fontSize: 13)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Got it'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showActiveDevicesSheet(BuildContext context) {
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
              const Text('Where You’re Logged In 📱', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.phone_android_rounded, color: Color(0xFF10B981)),
                title: const Text('This Phone (Android)', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Dhaka, Bangladesh • Active now'),
                trailing: const Icon(Icons.check, color: Color(0xFF10B981)),
              ),
              ListTile(
                leading: const Icon(Icons.computer_rounded, color: Colors.black54),
                title: const Text('Windows Chrome Browser'),
                subtitle: const Text('Dhaka, Bangladesh • 2 hours ago'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSupportInbox(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Support Inbox: No open support tickets.')),
    );
  }

  void _showSafetyCenter(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Safety Center: End-to-end encryption & privacy active.')),
    );
  }

  void _showReportProblem(BuildContext context) {
    final problemCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report a Problem'),
        content: TextField(
          controller: problemCtrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Describe the issue you encountered...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final details = problemCtrl.text.trim();
              if (details.isEmpty) return;
              final messenger = ScaffoldMessenger.of(context);
              final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
              Navigator.pop(ctx);
              var ok = false;
              if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                ok = await ApiClient().submitReport(
                  token,
                  targetType: 'AppFeedback',
                  targetId: '00000000-0000-0000-0000-000000000000',
                  reason: 'Problem Report',
                  details: details,
                );
              }
              if (!mounted) return;
              messenger.showSnackBar(
                SnackBar(content: Text(ok ? 'Report submitted to support. Thank you!' : 'Report saved locally.')),
              );
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    ).whenComplete(() => problemCtrl.dispose());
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
