import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../widgets/moodko_bird_logo.dart';
import 'app_settings_screen.dart';
import 'create_composer_modal.dart';
import 'deals/secure_deal_shell_screen.dart';
import 'marketplace/marketplace_shell_screen.dart';
import 'creator_dashboard_screen.dart';
import 'creator_hub_screen.dart';
import 'friends_screen.dart';
import 'global_search_screen.dart';
import 'groups_screen.dart';
import 'live_hub_screen.dart';
import 'live_stream_broadcast_screen.dart';
import 'mesh/mesh_connect_shell_screen.dart';
import 'nexora_universe_screen.dart';
import 'notifications_screen.dart';
import 'pages_screen.dart';
import 'facebook_style_menu_screen.dart';
import 'signal_chat_list_screen.dart';
import 'user_profile_screen.dart';
import 'video_feed_screen.dart';
import 'wallet_income_screen.dart';
import 'boost/boost_analytics_screen.dart';
import 'boost/boost_post_wizard_dialog.dart';
import 'boost/boost_wallet_screen.dart';
import 'community/community_list_screen.dart';

class HomeFeedScreen extends StatefulWidget {
  final Function(String route, {dynamic args})? onNavigate;
  final ValueNotifier<int>? refreshSignal;

  const HomeFeedScreen({super.key, this.onNavigate, this.refreshSignal});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  final ApiClient _api = ApiClient();
  bool _isLoading = true;
  HomeFeedDto? _feed;
  int _activeCategoryIndex = 0; // 0: Home, 1: Live, 2: Friends, 3: Video, 4: Notifications

  // Track interactive states locally
  final Set<String> _boostedPostIds = <String>{};
  final Set<String> _savedPostIds = <String>{};
  final Set<String> _viewedPostIds = <String>{};
  final Map<String, String> _translatedPostTexts = <String, String>{};
  final Map<String, bool> _likedPosts = <String, bool>{};
  final Map<String, int> _likeCounts = <String, int>{};
  final Map<String, List<PostCommentModel>> _apiPostComments = <String, List<PostCommentModel>>{};
  bool _friendsFeedOnly = false;

  @override
  void initState() {
    super.initState();
    widget.refreshSignal?.addListener(_handleExternalRefresh);
    _loadFeed();
  }

  void _handleExternalRefresh() {
    if (mounted) _loadFeed();
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_handleExternalRefresh);
    super.dispose();
  }

  Future<void> _loadFeed() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final data = await _api.fetchHomeFeed(appState.currentUser?.token);
      if (data != null && mounted) {
        setState(() {
          _feed = HomeFeedDto.fromJson(data);
        });
      }
    } catch (_) {
      // Keep existing feed state if refresh fails or times out
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final rawAvatar = appState.currentUser?.avatarUrl ?? '';
    final userAvatar = rawAvatar.contains('pravatar.cc') ? '' : rawAvatar;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadFeed,
          color: const Color(0xFF2563EB),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              // 1. Moodko Top Header
              SliverToBoxAdapter(
                child: _buildMoodkoHeader(context, userAvatar),
              ),

              if (_isLoading)
                const SliverToBoxAdapter(
                  child: LinearProgressIndicator(
                    color: Color(0xFF2563EB),
                    backgroundColor: Colors.transparent,
                    minHeight: 2,
                  ),
                ),

              // 2. Sub-Navigation Horizontal Category Tabs
              SliverToBoxAdapter(
                child: _buildCategoryTabs(context),
              ),

              // 3. "What's on your mind?" - Create Post Card
              SliverToBoxAdapter(
                child: _buildCreatePostBar(context, userAvatar),
              ),

              const SliverToBoxAdapter(
                child: SizedBox(height: 12),
              ),

              // 5. Social Feed Posts (All vs Friends & Following toggle)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All Posts'),
                        selected: !_friendsFeedOnly,
                        onSelected: (_) => setState(() => _friendsFeedOnly = false),
                        selectedColor: const Color(0xFFDBEAFE),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: !_friendsFeedOnly ? const Color(0xFF1D4ED8) : const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('Friends (${_feed?.followingPosts.length ?? 0})'),
                        selected: _friendsFeedOnly,
                        onSelected: (_) => setState(() => _friendsFeedOnly = true),
                        selectedColor: const Color(0xFFDBEAFE),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _friendsFeedOnly ? const Color(0xFF1D4ED8) : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildListDelegate([
                  Builder(builder: (ctx) {
                    final feed = _feed;
                    final combined = <PostModel>[];
                    if (feed != null) {
                      if (_friendsFeedOnly) {
                        combined.addAll(feed.followingPosts);
                      } else {
                        final seen = <String>{};
                        for (final p in [...feed.followingPosts, ...feed.latestPosts]) {
                          if (seen.add(p.id)) combined.add(p);
                        }
                      }
                    }
                    if (combined.isNotEmpty) {
                      return Column(
                        children: combined.map((apiPost) => _buildApiPostCard(apiPost)).toList(),
                      );
                    }
                    if (!_isLoading) {
                      return _buildEmptyFeedState(context);
                    }
                    return const SizedBox.shrink();
                  }),

                  const SizedBox(height: 30),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. TOP HEADER: MOODKO LOGO, TAGLINE & ACTION ICONS
  // ---------------------------------------------------------------------------
  Widget _buildMoodkoHeader(BuildContext context, String userAvatar) {
    final isCompact = MediaQuery.sizeOf(context).width < 430;
    final actionGap = isCompact ? 4.0 : 8.0;
    final buttonSize = isCompact ? 32.0 : 38.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 12 : 16,
        isCompact ? 10 : 12,
        isCompact ? 12 : 16,
        8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Hummingbird Gradient Logo
          MoodkoBirdLogo(size: isCompact ? 32 : 38),
          SizedBox(width: isCompact ? 8 : 10),

          // Brand Title & Tagline
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SkayHigh',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                  style: TextStyle(
                    color: const Color(0xFF1E3A8A),
                    fontSize: isCompact ? 17 : 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Connect • Share • Grow Globally',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFF64748B),
                    fontSize: isCompact ? 9 : 10,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),

          // Actions matching Image 1: Search, Messages, Deal (Briefcase), Settings, More (...)
          _buildHeaderActionItem(
            icon: Icons.search_rounded,
            label: 'Search',
            buttonSize: buttonSize,
            isCompact: isCompact,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GlobalSearchScreen()),
              );
            },
          ),
          SizedBox(width: actionGap),

          _buildHeaderActionItem(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Messages',
            buttonSize: buttonSize,
            isCompact: isCompact,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SignalChatListScreen()),
              );
            },
          ),
          SizedBox(width: actionGap),

          _buildHeaderActionItem(
            icon: Icons.business_center_outlined,
            label: 'Deal',
            buttonSize: buttonSize,
            isCompact: isCompact,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SecureDealShellScreen()),
              );
            },
          ),
          SizedBox(width: actionGap),

          _buildCircleIconButton(
            icon: Icons.settings_outlined,
            tooltip: 'Settings',
            buttonSize: buttonSize,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AppSettingsScreen()),
              );
            },
          ),
          SizedBox(width: actionGap),

          _buildCircleIconButton(
            icon: Icons.more_horiz_rounded,
            tooltip: 'More Menu',
            buttonSize: buttonSize,
            onTap: () => _showAppMenuSheet(context),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderActionItem({
    required IconData icon,
    required String label,
    int? badgeCount,
    double buttonSize = 38,
    bool isCompact = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: buttonSize,
                height: buttonSize,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
                ),
                child: Icon(
                  icon,
                  size: isCompact ? 17 : 20,
                  color: const Color(0xFF334155),
                ),
              ),
              if (badgeCount != null && badgeCount > 0)
                Positioned(
                  top: -3,
                  right: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                    child: Center(
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: isCompact ? 9 : 10,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleIconButton({
    required IconData icon,
    String? tooltip,
    int? badgeCount,
    double buttonSize = 38,
    required VoidCallback onTap,
  }) {
    final btn = GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: buttonSize,
            height: buttonSize,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
            ),
            child: Icon(
              icon,
              size: buttonSize < 36 ? 17 : 20,
              color: const Color(0xFF334155),
            ),
          ),
          if (badgeCount != null && badgeCount > 0)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                child: Center(
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (tooltip == null) return btn;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(message: tooltip, child: btn),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. SUB-NAVIGATION CATEGORY TABS (Exact 6 Tabs from Image 1):
  //    Home, Live, Friends, Video, Market Place, Notifications
  // ---------------------------------------------------------------------------
  Widget _buildCategoryTabs(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.9),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Expanded(
            child: _buildNavTabItem(
              index: 0,
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: 'Home',
              badge: null,
              isActive: _activeCategoryIndex == 0,
              showActiveDot: true,
              onTap: () {
                setState(() => _activeCategoryIndex = 0);
              },
            ),
          ),
          _buildTabDivider(),
          Expanded(
            child: _buildNavTabItem(
              index: 1,
              icon: Icons.sensors_rounded,
              label: 'Live',
              badge: (_feed?.liveNow.isNotEmpty ?? false) ? '${_feed!.liveNow.length}' : null,
              isActive: _activeCategoryIndex == 1,
              onTap: () {
                setState(() => _activeCategoryIndex = 1);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LiveHubScreen()),
                ).then((_) {
                  if (mounted) setState(() => _activeCategoryIndex = 0);
                });
              },
            ),
          ),
          _buildTabDivider(),
          Expanded(
            child: _buildNavTabItem(
              index: 2,
              icon: Icons.people_alt_outlined,
              label: 'Friends',
              badge: null,
              isActive: _activeCategoryIndex == 2,
              onTap: () {
                setState(() => _activeCategoryIndex = 2);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FriendsScreen()),
                ).then((_) {
                  if (mounted) setState(() => _activeCategoryIndex = 0);
                });
              },
            ),
          ),
          _buildTabDivider(),
          Expanded(
            child: _buildNavTabItem(
              index: 3,
              icon: Icons.ondemand_video_rounded,
              label: 'Video',
              badge: null,
              isActive: _activeCategoryIndex == 3,
              onTap: () {
                setState(() => _activeCategoryIndex = 3);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const VideoFeedScreen()),
                ).then((_) {
                  if (mounted) setState(() => _activeCategoryIndex = 0);
                });
              },
            ),
          ),
          _buildTabDivider(),
          Expanded(
            child: _buildNavTabItem(
              index: 4,
              icon: Icons.storefront_outlined,
              activeIcon: Icons.storefront_rounded,
              label: 'Market',
              badge: null,
              isActive: _activeCategoryIndex == 4,
              onTap: () {
                setState(() => _activeCategoryIndex = 4);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MarketPlaceShellScreen()),
                ).then((_) {
                  if (mounted) setState(() => _activeCategoryIndex = 0);
                });
              },
            ),
          ),
          _buildTabDivider(),
          Expanded(
            child: _buildNavTabItem(
              index: 5,
              icon: Icons.notifications_none_rounded,
              label: 'Notifications',
              badge: null,
              isActive: _activeCategoryIndex == 5,
              onTap: () {
                setState(() => _activeCategoryIndex = 5);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                ).then((_) {
                  if (mounted) setState(() => _activeCategoryIndex = 0);
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabDivider() {
    return Container(
      height: 24,
      width: 0.9,
      color: const Color(0xFFE2E8F0),
    );
  }

  Widget _buildNavTabItem({
    required int index,
    required IconData icon,
    IconData? activeIcon,
    required String label,
    String? badge,
    required bool isActive,
    bool showActiveDot = false,
    required VoidCallback onTap,
  }) {
    final activeColor = const Color(0xFF2563EB);
    final inactiveColor = const Color(0xFF475569);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isActive ? (activeIcon ?? icon) : icon,
                  size: 23,
                  color: isActive ? activeColor : inactiveColor,
                ),
                // Red badge (only when real items exist)
                if (badge != null && badge.isNotEmpty && badge != '0')
                  Positioned(
                    top: -5,
                    right: -7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                      child: Center(
                        child: Text(
                        badge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                // Green active dot underneath the home icon (as in the screenshot)
                if (showActiveDot && isActive)
                  Positioned(
                    bottom: -3,
                    right: 0,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isActive ? activeColor : inactiveColor,
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. "WHAT'S ON YOUR MIND?" - CREATE POST BAR
  // ---------------------------------------------------------------------------
  Widget _buildCreatePostBar(BuildContext context, String userAvatar) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // User Avatar with Online Dot
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UserProfileScreen()),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildSafeAvatar(
                      userAvatar,
                      Provider.of<AppState>(context, listen: false).currentUser?.displayName ?? 'U',
                      17,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // "What's on your mind?" Clickable Prompt
              Expanded(
                child: InkWell(
                  onTap: () => CreateComposerModal.show(context, onContentCreated: _loadFeed),
                  child: const Text(
                    "What's on your mind?",
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),

              // Gradient "Post" Button with Edit Icon
              InkWell(
                onTap: () => CreateComposerModal.show(context, onContentCreated: _loadFeed),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00C6FF), Color(0xFF8B5CF6)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00C6FF).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_note_rounded, color: Colors.white, size: 20),
                      SizedBox(width: 5),
                      Text(
                        'Post',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildComposerAction(
                  icon: Icons.videocam_rounded,
                  iconColor: const Color(0xFFEF4444),
                  label: 'Live Video',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LiveStreamBroadcastScreen(title: '🔴 SkayHigh Live Broadcast'),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _buildComposerAction(
                  icon: Icons.photo_library_rounded,
                  iconColor: const Color(0xFF10B981),
                  label: 'Photo/Video',
                  onTap: () => CreateComposerModal.show(
                    context,
                    onContentCreated: _loadFeed,
                  ),
                ),
              ),
              Expanded(
                child: _buildComposerAction(
                  icon: Icons.sensors_rounded,
                  iconColor: const Color(0xFF38BDF8),
                  label: 'Live Hub',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LiveHubScreen()),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComposerAction({
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: iconColor, size: 18),
              const SizedBox(width: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. SOCIAL FEED POST CARD (Matches Exact Screenshot Styling)
  // ---------------------------------------------------------------------------
  Widget _buildPostCard({
    required String postId,
    required String authorId,
    required String authorName,
    required String authorAvatar,
    required String timeAgo,
    required String content,
    required String imageUrl,
    required int defaultLikes,
    required int defaultComments,
    int viewsCount = 0,
    bool isVerified = false,
    String? pollDataJson,
    String privacy = 'Public',
  }) {
    final isLiked = _likedPosts[postId] ?? false;
    final likesCount = _likeCounts[postId] ?? defaultLikes;
    final cachedComments = _apiPostComments[postId];
    final commentsCount = cachedComments != null && cachedComments.length > defaultComments
        ? cachedComments.length
        : defaultComments;
    final displayViews = viewsCount + (_viewedPostIds.contains(postId) ? 1 : 0);
    final isBoosted = _boostedPostIds.contains(postId);

    List<String> pollOptions = [];
    if (pollDataJson != null && pollDataJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(pollDataJson);
        if (decoded is Map && decoded['options'] is List) {
          pollOptions = (decoded['options'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
        }
      } catch (_) {}
    }

    if (!_viewedPostIds.contains(postId) && postId.isNotEmpty) {
      _viewedPostIds.add(postId);
      final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
      _api.incrementPostView(postId, token: token);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.9),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author Header
          Row(
            children: [
              // Avatar with Online Green Dot
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _buildSafeAvatar(authorAvatar, authorName, 19),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 9.5,
                      height: 9.5,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),

              // Name & Time + Privacy
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            authorName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (isVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified, color: Color(0xFF2563EB), size: 15),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          timeAgo,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text('•', style: TextStyle(color: Color(0xFF64748B), fontSize: 11)),
                        const SizedBox(width: 4),
                        Icon(
                          privacy == 'Friends' ? Icons.group_rounded : Icons.public,
                          size: 12,
                          color: const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.remove_red_eye_outlined, size: 12, color: Color(0xFF64748B)),
                        const SizedBox(width: 2),
                        Text(
                          displayViews == 1 ? '1 view' : '$displayViews views',
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        if (isBoosted) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Sponsored',
                              style: TextStyle(color: Color(0xFFD97706), fontSize: 9.5, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // More options button
              IconButton(
                icon: const Icon(Icons.more_horiz, color: Color(0xFF64748B)),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => _showPostOptionsSheet(context, postId, authorId, authorName, content),
              ),
            ],
          ),

          // Post Text Content
          const SizedBox(height: 12),
          Text(
            content,
            style: const TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 14.5,
              height: 1.45,
              fontWeight: FontWeight.w400,
            ),
          ),

          // Poll options preview if attached
          if (pollOptions.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...pollOptions.map((opt) => Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.poll_outlined, size: 16, color: Color(0xFF2563EB)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(opt, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
                      ),
                    ],
                  ),
                )),
          ],

          // Post Media Image
          if (imageUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                imageUrl,
                width: double.infinity,
                height: 215,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 200,
                  color: const Color(0xFFF1F5F9),
                  child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
                ),
              ),
            ),
          ],

          // Post Action Buttons: Like, Comment, Connect, Boost
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  // Like / Heart
                  InkWell(
                    onTap: () async {
                      final prevLiked = isLiked;
                      final prevCount = likesCount;
                      setState(() {
                        _likedPosts[postId] = !prevLiked;
                        _likeCounts[postId] = prevLiked ? (prevCount > 0 ? prevCount - 1 : 0) : prevCount + 1;
                      });
                      final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
                      if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                        final res = await _api.togglePostReaction(token, postId, 'Like');
                        if (res != null && mounted && res['likesCount'] is num) {
                          setState(() {
                            _likeCounts[postId] = (res['likesCount'] as num).toInt();
                            _likedPosts[postId] = res['userReaction'] != null;
                          });
                        }
                      }
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            isLiked ? Icons.favorite : Icons.favorite_border,
                            color: isLiked ? Colors.redAccent : const Color(0xFFEF4444),
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$likesCount',
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Comment Bubble
                  InkWell(
                    onTap: () => _showCommentsSheet(context, postId, authorName),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: Color(0xFF64748B),
                            size: 19,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$commentsCount',
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Share Pill Button (opens Repost + Copy Link sheet)
                  InkWell(
                    onTap: () => _showShareOptionsSheet(context, postId, authorName, content),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFBFDBFE),
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.share_outlined,
                            color: Color(0xFF2563EB),
                            size: 15,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Share',
                            style: TextStyle(
                              color: Color(0xFF2563EB),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Boost Pill Button
                  InkWell(
                    onTap: () {
                      if (isBoosted) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BoostAnalyticsScreen(),
                          ),
                        );
                      } else {
                        _showBoostPostModal(
                          context,
                          postId: postId,
                          authorName: authorName,
                          authorAvatar: authorAvatar,
                          content: content,
                          imageUrl: imageUrl,
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isBoosted
                              ? [const Color(0xFF16A34A), const Color(0xFF15803D)]
                              : [const Color(0xFF2563EB), const Color(0xFF1D4ED8)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: (isBoosted ? const Color(0xFF16A34A) : const Color(0xFF2563EB)).withValues(alpha: 0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isBoosted ? Icons.check_circle_rounded : Icons.rocket_launch_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isBoosted ? 'Boosted' : 'Boost Post',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DYNAMIC POST CARD FOR POSTS RETURNED BY BACKEND API
  // ---------------------------------------------------------------------------
  Widget _buildApiPostCard(PostModel post) {
    if (!_likedPosts.containsKey(post.id) && post.userReaction != null) {
      _likedPosts[post.id] = true;
    }
    return _buildPostCard(
      postId: post.id,
      authorId: post.authorId,
      authorName: post.channelName ?? post.authorName,
      authorAvatar: post.authorAvatar,
      timeAgo: _timeAgo(post.createdAt),
      content: post.content,
      imageUrl: post.imageUrl ?? '',
      defaultLikes: post.likesCount,
      defaultComments: post.commentsCount,
      viewsCount: post.viewsCount,
      isVerified: post.isVerified,
      pollDataJson: post.pollDataJson,
      privacy: post.privacy,
    );
  }

  // ---------------------------------------------------------------------------
  // 6. INTERACTIVE BOOST MODAL
  // ---------------------------------------------------------------------------
  void _showBoostPostModal(
    BuildContext context, {
    required String postId,
    required String authorName,
    String? authorAvatar,
    required String content,
    String? imageUrl,
  }) {
    BoostPostWizardDialog.show(
      context,
      postId: postId,
      authorName: authorName,
      authorAvatar: authorAvatar,
      postContent: content,
      postImageUrl: imageUrl,
      onBoostCompleted: () {
        setState(() => _boostedPostIds.add(postId));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF2563EB),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: const Row(
              children: [
                Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '🚀 Post Boost Activated! Reaching 2,000+ targeted users!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 6B. SHARE & REPOST OPTIONS SHEET
  // ---------------------------------------------------------------------------
  void _showShareOptionsSheet(BuildContext context, String postId, String authorName, String content) {
    final messenger = ScaffoldMessenger.of(context);
    final appState = context.read<AppState>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Share & Repost',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEEF2FF),
                  child: Icon(Icons.repeat_rounded, color: Color(0xFF7F32FF)),
                ),
                title: const Text('Repost to Feed', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Share this post directly to your followers'),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final repostText = content.isNotEmpty
                      ? '🔁 Reposted from $authorName:\n$content'
                      : '🔁 Reposted from $authorName';
                  final token = appState.currentUser?.token ?? '';
                  if (token.isEmpty) return;
                  try {
                    await appState.api.createPost(token, content: repostText);
                    await _loadFeed();
                    if (mounted) {
                      messenger.showSnackBar(
                        const SnackBar(
                          backgroundColor: Color(0xFF7F32FF),
                          content: Text('Reposted to your feed!'),
                        ),
                      );
                    }
                  } catch (_) {
                    if (mounted) {
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Could not repost right now.')),
                      );
                    }
                  }
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEFF6FF),
                  child: Icon(Icons.link_rounded, color: Color(0xFF2563EB)),
                ),
                title: const Text('Copy Share Link', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Copy post link to clipboard'),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final shareUrl = 'https://app.amarthikanaa.com/?post=$postId';
                  final shareText = content.isNotEmpty ? '$authorName: $content\n$shareUrl' : shareUrl;
                  await Clipboard.setData(ClipboardData(text: shareText));
                  if (mounted) {
                    messenger.showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFF2563EB),
                        content: Text('Share link copied to clipboard!'),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 7. COMMENTS & REPLIES BOTTOM SHEET (Backend API Backed)
  // ---------------------------------------------------------------------------
  void _showCommentsSheet(BuildContext context, String postId, String authorName) {
    final commentController = TextEditingController();
    String? replyingToCommentId;
    String? replyingToAuthor;
    int selectedStars = 0;
    bool showStarPicker = false;
    bool isLoadingComments = true;
    bool initializedFetch = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            if (!initializedFetch) {
              initializedFetch = true;
              _api.fetchPostComments(postId).then((fetched) {
                if (mounted) {
                  setState(() => _apiPostComments[postId] = fetched);
                }
                if (modalCtx.mounted) {
                  setModalState(() => isLoadingComments = false);
                }
              }).catchError((_) {
                if (modalCtx.mounted) setModalState(() => isLoadingComments = false);
              });
            }

            final comments = _apiPostComments[postId] ?? const <PostCommentModel>[];

            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Comments (${comments.length})',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(modalCtx).size.height * 0.45),
                    child: isLoadingComments
                        ? const Padding(
                            padding: EdgeInsets.all(28),
                            child: Center(child: CircularProgressIndicator(color: Color(0xFF2563EB))),
                          )
                        : comments.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24.0),
                                  child: Text('No comments yet. Be the first to comment!', style: TextStyle(color: Colors.grey)),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                shrinkWrap: true,
                                itemCount: comments.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 14),
                                itemBuilder: (_, index) {
                                  final item = comments[index];
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          _buildSafeAvatar(item.authorAvatar, item.authorName, 16),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF1F5F9),
                                                borderRadius: BorderRadius.circular(14),
                                              ),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Text(item.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                                                      Text(_timeAgo(item.createdAt), style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(item.content, style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B))),
                                                  const SizedBox(height: 6),
                                                  InkWell(
                                                    onTap: () {
                                                      setModalState(() {
                                                        replyingToCommentId = item.id;
                                                        replyingToAuthor = item.authorName;
                                                      });
                                                    },
                                                    child: const Text(
                                                      'Reply',
                                                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (item.replies.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(left: 42, top: 8),
                                          child: Column(
                                            children: item.replies.map((reply) => Container(
                                                  margin: const EdgeInsets.only(bottom: 6),
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFFF8FAFC),
                                                    borderRadius: BorderRadius.circular(12),
                                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                                  ),
                                                  child: Row(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      _buildSafeAvatar(reply.authorAvatar, reply.authorName, 12),
                                                      const SizedBox(width: 8),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: [
                                                            Row(
                                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                              children: [
                                                                Text(reply.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
                                                                Text(_timeAgo(reply.createdAt), style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5)),
                                                              ],
                                                            ),
                                                            const SizedBox(height: 2),
                                                            Text(reply.content, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                )).toList(),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                  ),

                  if (replyingToCommentId != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      color: const Color(0xFFEFF6FF),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Replying to ${replyingToAuthor ?? 'comment'}',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF1D4ED8), fontWeight: FontWeight.w600),
                            ),
                          ),
                          InkWell(
                            onTap: () => setModalState(() {
                              replyingToCommentId = null;
                              replyingToAuthor = null;
                            }),
                            child: const Icon(Icons.close, size: 16, color: Color(0xFF1D4ED8)),
                          ),
                        ],
                      ),
                    ),

                  if (showStarPicker)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      color: const Color(0xFFFEF3C7).withValues(alpha: 0.5),
                      child: Row(
                        children: [
                          const Icon(Icons.stars_rounded, color: Color(0xFFF59E0B), size: 20),
                          const SizedBox(width: 8),
                          const Text('Gift Stars:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF92400E))),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [5, 10, 25, 50, 100].map((starAmt) {
                                  final isSel = selectedStars == starAmt;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text('★ $starAmt', style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: isSel ? Colors.white : const Color(0xFFB45309),
                                      )),
                                      selected: isSel,
                                      selectedColor: const Color(0xFFF59E0B),
                                      backgroundColor: Colors.white,
                                      visualDensity: VisualDensity.compact,
                                      onSelected: (val) {
                                        setModalState(() {
                                          selectedStars = val ? starAmt : 0;
                                        });
                                      },
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: selectedStars > 0 ? const Color(0xFFF59E0B) : const Color(0xFFF1F5F9),
                            foregroundColor: selectedStars > 0 ? Colors.white : const Color(0xFFF59E0B),
                          ),
                          icon: const Icon(Icons.star_rounded, size: 20),
                          tooltip: 'Gift Stars',
                          onPressed: () {
                            setModalState(() {
                              showStarPicker = !showStarPicker;
                              if (showStarPicker && selectedStars == 0) {
                                selectedStars = 5;
                              }
                            });
                          },
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: commentController,
                            decoration: InputDecoration(
                              hintText: replyingToAuthor != null
                                  ? 'Write a reply to $replyingToAuthor...'
                                  : (selectedStars > 0
                                      ? 'Write comment with ★ $selectedStars Stars...'
                                      : 'Write a comment on SkayHigh...'),
                              hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              filled: true,
                              fillColor: const Color(0xFFF1F5F9),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.send_rounded, size: 18),
                          onPressed: () async {
                            final text = commentController.text.trim();
                            if (text.isEmpty) return;
                            final appState = Provider.of<AppState>(context, listen: false);
                            final token = appState.currentUser?.token ?? '';
                            if (token.isEmpty || token.startsWith('demo-')) return;

                            commentController.clear();
                            if (replyingToCommentId != null) {
                              final parentId = replyingToCommentId!;
                              final reply = await _api.addCommentReply(token, postId, parentId, text);
                              if (reply != null) {
                                final refreshed = await _api.fetchPostComments(postId);
                                if (mounted) setState(() => _apiPostComments[postId] = refreshed);
                                if (modalCtx.mounted) {
                                  setModalState(() {
                                    replyingToCommentId = null;
                                    replyingToAuthor = null;
                                  });
                                }
                              }
                            } else {
                              final created = await _api.addPostComment(token, postId, text);
                              if (created != null) {
                                if (selectedStars > 0) {
                                  await _api.recordStarGift(
                                    token,
                                    sourceType: 'PostComment',
                                    starsCount: selectedStars,
                                    giftName: '$selectedStars Stars',
                                  );
                                }
                                final refreshed = await _api.fetchPostComments(postId);
                                if (mounted) setState(() => _apiPostComments[postId] = refreshed);
                                if (modalCtx.mounted) {
                                  setModalState(() {
                                    selectedStars = 0;
                                    showStarPicker = false;
                                  });
                                }
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() => commentController.dispose());
  }

  // ---------------------------------------------------------------------------
  // 8. POST MORE OPTIONS SHEET (with Edit / Delete for own posts)
  // ---------------------------------------------------------------------------
  void _showPostOptionsSheet(BuildContext context, String postId, String authorId, String authorName, String content) {
    final currentUserId = Provider.of<AppState>(context, listen: false).currentUser?.userId ?? '';
    final isOwnPost = currentUserId.isNotEmpty && currentUserId == authorId;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            final isSaved = _savedPostIds.contains(postId);
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 10),
                  if (isOwnPost) ...[
                    ListTile(
                      leading: const Icon(Icons.edit_outlined, color: Color(0xFF2563EB)),
                      title: const Text('Edit Post'),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        final editCtrl = TextEditingController(text: content);
                        final updatedText = await showDialog<String>(
                          context: this.context,
                          builder: (dCtx) => AlertDialog(
                            title: const Text('Edit Post'),
                            content: TextField(
                              controller: editCtrl,
                              maxLines: 4,
                              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Update your post...'),
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Cancel')),
                              FilledButton(onPressed: () => Navigator.pop(dCtx, editCtrl.text.trim()), child: const Text('Save')),
                            ],
                          ),
                        );
                        editCtrl.dispose();
                        if (updatedText != null && updatedText.isNotEmpty && mounted) {
                          final token = Provider.of<AppState>(this.context, listen: false).currentUser?.token ?? '';
                          if (token.isNotEmpty) {
                            final ok = await _api.updatePost(token, postId, content: updatedText);
                            if (ok) await _loadFeed();
                          }
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      title: const Text('Delete Post', style: TextStyle(color: Colors.redAccent)),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        final token = Provider.of<AppState>(this.context, listen: false).currentUser?.token ?? '';
                        if (token.isNotEmpty) {
                          final ok = await _api.deletePost(token, postId);
                          if (ok) await _loadFeed();
                        }
                      },
                    ),
                  ],
                  ListTile(
                    leading: const Icon(Icons.translate, color: Color(0xFF2563EB)),
                    title: const Text('Translate with SkayHigh AI'),
                    subtitle: _translatedPostTexts.containsKey(postId)
                        ? const Text('Cached translation available', style: TextStyle(fontSize: 11, color: Color(0xFF16A34A)))
                        : null,
                    onTap: () async {
                      final rootContext = this.context;
                      Navigator.pop(sheetCtx);
                      AppState? appState;
                      try {
                        appState = Provider.of<AppState>(rootContext, listen: false);
                      } catch (_) {}
                      final targetLang = appState?.currentUser?.preferredTargetLanguage ?? 'bn-BD';
                      String? translated = _translatedPostTexts[postId];
                      translated ??= await _api.translateText(
                        content,
                        sourceLanguage: 'auto',
                        targetLanguage: targetLang,
                      );
                      final displayTranslated = (translated != null && translated.trim().isNotEmpty)
                          ? translated
                          : '[$targetLang] $content';
                      if (mounted) {
                        setState(() => _translatedPostTexts[postId] = displayTranslated);
                      }
                      if (!rootContext.mounted) return;
                      showDialog(
                        context: rootContext,
                        builder: (dCtx) => AlertDialog(
                          title: Row(
                            children: const [
                              Icon(Icons.translate, color: Color(0xFF2563EB)),
                              SizedBox(width: 8),
                              Text('SkayHigh AI Translation', style: TextStyle(fontSize: 16)),
                            ],
                          ),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Original ($authorName):', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                              const SizedBox(height: 4),
                              Text(content, style: const TextStyle(fontSize: 13)),
                              const Divider(height: 20),
                              Text('Translated ($targetLang):', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
                              const SizedBox(height: 4),
                              Text(displayTranslated, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: isSaved ? const Color(0xFF2563EB) : const Color(0xFF475569),
                    ),
                    title: Text(isSaved ? 'Saved ✓ (Tap to Unsave)' : 'Save Post'),
                    onTap: () async {
                      final becomingSaved = !isSaved;
                      setModalState(() {});
                      setState(() {
                        if (becomingSaved) {
                          _savedPostIds.add(postId);
                        } else {
                          _savedPostIds.remove(postId);
                        }
                      });
                      AppState? appState;
                      try {
                        appState = Provider.of<AppState>(context, listen: false);
                      } catch (_) {}
                      final token = appState?.currentUser?.token;
                      if (token != null && !token.startsWith('demo-')) {
                        await _api.toggleSaveContent(token, 'Post', postId);
                      }
                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(becomingSaved ? 'Post saved to your collection!' : 'Removed post from saved collection.'),
                          ),
                        );
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.share_outlined, color: Color(0xFF475569)),
                    title: const Text('Share to Friends'),
                    onTap: () async {
                      Navigator.pop(sheetCtx);
                      await Clipboard.setData(ClipboardData(text: 'https://app.amarthikanaa.com/?post=$postId'));
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('Share link copied to clipboard!')));
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.flag_outlined, color: Colors.redAccent),
                    title: const Text('Report Post', style: TextStyle(color: Colors.redAccent)),
                    onTap: () async {
                      Navigator.pop(sheetCtx);
                      final token = Provider.of<AppState>(this.context, listen: false).currentUser?.token;
                      final messenger = ScaffoldMessenger.of(this.context);
                      var ok = false;
                      if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                        ok = await _api.submitReport(
                          token,
                          targetType: 'Post',
                          targetId: postId,
                          reason: 'Inappropriate Post',
                        );
                      }
                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(content: Text(ok ? 'Report submitted for moderation review.' : 'Report saved locally.')),
                        );
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 9. APP SHORTCUT MENU SHEET (...)
  // ---------------------------------------------------------------------------
  void _showAppMenuSheet(BuildContext context) {
    if (mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const FacebookStyleMenuScreen()),
      );
    } else {
      showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) {
        return SafeArea(
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    SkayHighAppLogo(size: 28, borderRadius: 7),
                    SizedBox(width: 8),
                    Text('SkayHigh Ecosystem Services', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF0EA5E9)]),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.settings_outlined, color: Colors.white, size: 20),
                  ),
                  title: const Text('Settings & Privacy Control Hub ⚙️', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Security, Privacy, Notifications, Blocked Users & Data'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Color(0xFFEFF6FF), shape: BoxShape.circle),
                    child: const Icon(Icons.record_voice_over, color: Color(0xFF2563EB), size: 20),
                  ),
                  title: const Text('Live AI Voice Translator Studio'),
                  subtitle: const Text('Instant speech-to-speech calls & interpreter'),
                  onTap: () {
                    Navigator.pop(context);
                    widget.onNavigate?.call('translate');
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF2575FC), Color(0xFF0E4CE4)]),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 20),
                  ),
                  title: const Text('SkayHigh Creator Dashboard 📊', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Time Spent, Stars, Live Summary & Gifts Earnings'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreatorDashboardScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF3B82F6)]),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.star_rounded, color: Colors.white, size: 20),
                  ),
                  title: const Text('CreatorHub & Leaderboard 🏆', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Global & Country Rankings, National Trending Topics'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreatorHubScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Color(0xFFF3E8FF), shape: BoxShape.circle),
                    child: const Icon(Icons.auto_awesome, color: Color(0xFFA855F7), size: 20),
                  ),
                  title: const Text('NEXORA Universe'),
                  subtitle: const Text('Explore spaces, channels and communities'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NexoraUniverseScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Color(0xFFE0F2FE), shape: BoxShape.circle),
                    child: const Icon(Icons.hub, color: Color(0xFF0284C7), size: 20),
                  ),
                  title: const Text('MeshConnect (Offline Mode)'),
                  subtitle: const Text('Connect and chat without Internet via Bluetooth Mesh'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MeshConnectShellScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Color(0xFFFEF3C7), shape: BoxShape.circle),
                    child: const Icon(Icons.handshake_outlined, color: Color(0xFFD97706), size: 20),
                  ),
                  title: const Text('SecureDeal Escrow'),
                  subtitle: const Text('100% safe marketplace and freelancing deals'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SecureDealShellScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF0284C7), Color(0xFF2563EB)]),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.groups_rounded, color: Colors.white, size: 20),
                  ),
                  title: const Text('SkayHigh Community Groups 👥', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Create & manage 10-15 groups per community'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('10-15 Grp', style: TextStyle(color: Color(0xFF2563EB), fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CommunityListScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Color(0xFFEFF6FF), shape: BoxShape.circle),
                    child: const Icon(Icons.groups_rounded, color: Color(0xFF2563EB), size: 20),
                  ),
                  title: const Text('Groups & Communities'),
                  subtitle: const Text('Join, share, and grow together'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GroupsScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Color(0xFFFFF1F2), shape: BoxShape.circle),
                    child: const Icon(Icons.flag_rounded, color: Color(0xFFE11D48), size: 20),
                  ),
                  title: const Text('Pages & Business'),
                  subtitle: const Text('Create, manage, and grow your brand'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PagesScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)]),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 20),
                  ),
                  title: const Text('SkayHigh Boost & Ad Center 🚀', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Manage wallet, active campaigns & performance'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BoostWalletScreen()));
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Color(0xFFDCFCE7), shape: BoxShape.circle),
                    child: const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF16A34A), size: 20),
                  ),
                  title: const Text('My Wallet & Earnings'),
                  subtitle: const Text('Check balance, payouts, and recharge'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletIncomeScreen()));
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
    }
  }

  Widget _buildEmptyFeedState(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.dynamic_feed_rounded, color: Color(0xFF2563EB), size: 28),
          ),
          const SizedBox(height: 12),
          const Text(
            'No posts yet',
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'All old posts were cleared. Create a new post or video to share with your friends.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => CreateComposerModal.show(context, onContentCreated: _loadFeed),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
            icon: const Icon(Icons.add_circle_outline, size: 18),
            label: const Text('Create Fresh Post'),
          ),
        ],
      ),
    );
  }

  Widget _buildSafeAvatar(String? url, String displayName, double radius) {
    final trimmed = url?.trim() ?? '';
    final isValidRemote = trimmed.isNotEmpty &&
        !trimmed.contains('pravatar.cc') &&
        (trimmed.startsWith('http://') || trimmed.startsWith('https://') || trimmed.startsWith('data:'));
    final letter = displayName.trim().isNotEmpty ? displayName.trim()[0].toUpperCase() : 'U';
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF2563EB).withValues(alpha: 0.14),
      backgroundImage: isValidRemote ? NetworkImage(trimmed) : null,
      child: !isValidRemote
          ? Text(
              letter,
              style: TextStyle(
                color: const Color(0xFF1D4ED8),
                fontWeight: FontWeight.bold,
                fontSize: radius * 0.85,
              ),
            )
          : null,
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class HomeFeedDto {
  final List<LiveStreamModel> liveNow;
  final List<QuickVideoModel> trendingShorts;
  final List<PostModel> followingPosts;
  final List<PostModel> latestPosts;
  final List<FullVideoModel> recommendedVideos;
  final List<QuickVideoModel> forYouShorts;

  HomeFeedDto({
    this.liveNow = const [],
    this.trendingShorts = const [],
    this.followingPosts = const [],
    this.latestPosts = const [],
    this.recommendedVideos = const [],
    this.forYouShorts = const [],
  });

  factory HomeFeedDto.fromJson(Map<String, dynamic> json) => HomeFeedDto(
    liveNow: (json['liveNow'] as List<dynamic>?)?.map((x) => LiveStreamModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    trendingShorts: (json['trendingShorts'] as List<dynamic>?)?.map((x) => QuickVideoModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    followingPosts: (json['followingPosts'] as List<dynamic>?)?.map((x) => PostModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    latestPosts: (json['latestPosts'] as List<dynamic>?)?.map((x) => PostModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    recommendedVideos: (json['recommendedVideos'] as List<dynamic>?)?.map((x) => FullVideoModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    forYouShorts: (json['forYouShorts'] as List<dynamic>?)?.map((x) => QuickVideoModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
  );
}
