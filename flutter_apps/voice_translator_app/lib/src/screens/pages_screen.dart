import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../widgets/floating_mini_player_overlay.dart';
import 'marketplace/marketplace_shell_screen.dart';
import 'friends_screen.dart';
import 'groups_screen.dart';
import 'shorts_feed_screen.dart';
import 'app_settings_screen.dart';

enum PageTabFilter { yourPages, discover, suggested, liked }

class PageItemModel {
  final String id;
  final String name;
  final String? avatarUrl;
  final String? initials;
  final Color? initialsBgColor;
  final String followersCount;
  final String category;
  final String latestPost;
  final bool hasLeafBadge;

  PageItemModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.initials,
    this.initialsBgColor,
    required this.followersCount,
    required this.category,
    required this.latestPost,
    this.hasLeafBadge = false,
  });
}

class PagesScreen extends StatefulWidget {
  const PagesScreen({super.key});

  @override
  State<PagesScreen> createState() => _PagesScreenState();
}

class _PagesScreenState extends State<PagesScreen> {
  PageTabFilter _selectedTab = PageTabFilter.yourPages;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  // Primary list of 6 pages matching the screenshot
  final List<PageItemModel> _yourPages = [
    PageItemModel(
      id: 'page-1',
      name: "Kisma's Fashion House",
      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=300&q=80',
      followersCount: '28K followers',
      category: 'Business',
      latestPost: 'Latest: New collection is out! ✨',
    ),
    PageItemModel(
      id: 'page-2',
      name: 'Travel With Us',
      avatarUrl: 'https://images.unsplash.com/photo-1469854523086-cc02fe5d8800?auto=format&fit=crop&w=300&q=80',
      followersCount: '76K followers',
      category: 'Travel',
      latestPost: 'Latest: Explore the world with us 🌍',
    ),
    PageItemModel(
      id: 'page-3',
      name: 'Tech Zone',
      initials: 'TZ',
      initialsBgColor: const Color(0xFF0369A1),
      followersCount: '42K followers',
      category: 'Technology',
      latestPost: 'Latest: New tech reviews & tips',
    ),
    PageItemModel(
      id: 'page-4',
      name: 'Food Gallery',
      avatarUrl: 'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=300&q=80',
      followersCount: '18K followers',
      category: 'Food & Drink',
      latestPost: 'Latest: Special discount this week 🍽️',
    ),
    PageItemModel(
      id: 'page-5',
      name: 'Motivation Hub',
      avatarUrl: 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=300&q=80',
      followersCount: '33K followers',
      category: 'Community',
      latestPost: 'Latest: Be a better version of yourself 💙',
    ),
    PageItemModel(
      id: 'page-6',
      name: 'Green Life',
      avatarUrl: 'https://images.unsplash.com/photo-1518531933037-91b2f5f229cc?auto=format&fit=crop&w=300&q=80',
      followersCount: '12K followers',
      category: 'Environment',
      latestPost: 'Latest: Small steps for a greener planet 🌱',
      hasLeafBadge: true,
    ),
  ];

  // Discover & Suggested Pages
  final List<PageItemModel> _discoverPages = [
    PageItemModel(
      id: 'page-d1',
      name: 'AI Innovations Lab',
      initials: 'AI',
      initialsBgColor: const Color(0xFF7C3AED),
      followersCount: '120K followers',
      category: 'Technology',
      latestPost: 'Latest: Next-gen voice translation benchmark!',
    ),
    PageItemModel(
      id: 'page-d2',
      name: 'Global News Daily',
      avatarUrl: 'https://images.unsplash.com/photo-1504711434969-e33886168f5c?auto=format&fit=crop&w=300&q=80',
      followersCount: '250K followers',
      category: 'Media',
      latestPost: 'Latest: Global economy & tech trends today',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadChannelsFromApi();
    });
  }

  Future<void> _loadChannelsFromApi() async {
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final channels = await appState.api.fetchChannels();
      if (channels.isNotEmpty && mounted) {
        setState(() {
          for (final c in channels) {
            if (!_yourPages.any((existing) => existing.id == c.id)) {
              _yourPages.insert(
                0,
                PageItemModel(
                  id: c.id,
                  name: c.name,
                  avatarUrl: c.avatarUrl,
                  initials: c.name.length >= 2 ? c.name.substring(0, 2).toUpperCase() : 'PG',
                  initialsBgColor: const Color(0xFF2563EB),
                  followersCount: '${c.subscribersCount} followers',
                  category: c.category,
                  latestPost: (c.description != null && c.description!.isNotEmpty)
                      ? 'Latest: ${c.description}'
                      : 'Latest: Welcome to our official page!',
                ),
              );
            }
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final activeList = _selectedTab == PageTabFilter.discover || _selectedTab == PageTabFilter.suggested
        ? _discoverPages
        : _selectedTab == PageTabFilter.liked
            ? _yourPages.take(4).toList()
            : _yourPages;

    final displayedPages = query.isEmpty
        ? activeList
        : activeList.where((p) => p.name.toLowerCase().contains(query) || p.latestPost.toLowerCase().contains(query)).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // 1. TOP HEADER (Back, Pages, Subtitle, Search, Plus)
                _buildHeader(context),

                // Search Bar when active
                if (_isSearching) _buildSearchBar(),

                // 2. HORIZONTAL TAB PILLS (Your Pages, Discover, Suggested, Liked)
                _buildTabPills(),

                const SizedBox(height: 8),

                // 3. MAIN SCROLLABLE CONTENT
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    children: [
                      // 3 Quick Action Cards (Create Page, Manage, Page Insights)
                      _buildQuickActionCards(),

                      const SizedBox(height: 18),

                      // Section Title: Your Pages (6) • See All >
                      _buildSectionTitle(count: activeList.length),

                      const SizedBox(height: 12),

                      // Pages List
                      if (displayedPages.isEmpty)
                        _buildEmptyState()
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: displayedPages.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            return _buildPageTile(displayedPages[index]);
                          },
                        ),

                      const SizedBox(height: 20),

                      // Bottom Promo Banner: Create Page (Show the world what you do)
                      _buildBottomPromoBanner(),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),

                // 4. BOTTOM 6-TAB FACEBOOK NAVIGATION BAR
                _buildBottomNavigationBar(context),
              ],
            ),

            // Persistent Floating Mini-Player for PiP videos
            const FloatingMiniPlayerOverlay(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. HEADER
  // ---------------------------------------------------------------------------
  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: Colors.white,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 22),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'Pages',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.4,
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  'Create • Manage • Grow',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search_rounded,
              color: const Color(0xFF0F172A),
              size: 26,
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) _searchController.clear();
              });
            },
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () => _showCreatePageDialog(context),
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFF2563EB),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Search pages, brands, topics...',
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          prefixIcon: const Icon(Icons.search, color: Color(0xFF64748B), size: 20),
          filled: true,
          fillColor: const Color(0xFFF1F5F9),
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. TAB PILLS BAR (Your Pages, Discover, Suggested, Liked)
  // ---------------------------------------------------------------------------
  Widget _buildTabPills() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterPill(
              title: 'Your Pages',
              icon: Icons.flag_rounded,
              filter: PageTabFilter.yourPages,
              hasActiveHighlight: true,
            ),
            const SizedBox(width: 8),
            _buildFilterPill(
              title: 'Discover',
              icon: Icons.explore_outlined,
              filter: PageTabFilter.discover,
            ),
            const SizedBox(width: 8),
            _buildFilterPill(
              title: 'Suggested',
              icon: Icons.auto_awesome_rounded,
              filter: PageTabFilter.suggested,
            ),
            const SizedBox(width: 8),
            _buildFilterPill(
              title: 'Liked',
              icon: Icons.thumb_up_rounded,
              filter: PageTabFilter.liked,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPill({
    required String title,
    required IconData icon,
    required PageTabFilter filter,
    bool hasActiveHighlight = false,
  }) {
    final isSelected = _selectedTab == filter;
    final Color bgColor = isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9);
    final Color textColor = isSelected ? const Color(0xFF2563EB) : const Color(0xFF334155);
    final Color borderColor = isSelected ? const Color(0xFFBFDBFE) : Colors.transparent;

    return InkWell(
      onTap: () {
        setState(() => _selectedTab = filter);
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: textColor),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. 3 QUICK ACTION CARDS (Create Page [Blue], Manage [Pink], Page Insights [Green])
  // ---------------------------------------------------------------------------
  Widget _buildQuickActionCards() {
    return Row(
      children: [
        // 1. Create Page (Blue)
        Expanded(
          child: _buildActionCard(
            bgColor: const Color(0xFFEFF6FF),
            borderColor: const Color(0xFFDBEAFE),
            iconBgGradient: const LinearGradient(
              colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.add_rounded,
            title: 'Create\nPage',
            subtitle: 'Build your brand\nor business',
            onTap: () => _showCreatePageDialog(context),
          ),
        ),
        const SizedBox(width: 10),

        // 2. Manage (Pink / Rose)
        Expanded(
          child: _buildActionCard(
            bgColor: const Color(0xFFFFF1F2),
            borderColor: const Color(0xFFFFE4E6),
            iconBgGradient: const LinearGradient(
              colors: [Color(0xFFFB7185), Color(0xFFE11D48)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.settings_rounded,
            title: 'Manage',
            subtitle: 'Your pages\nin one place',
            onTap: () => _showManageModal(context),
          ),
        ),
        const SizedBox(width: 10),

        // 3. Page Insights (Emerald Green)
        Expanded(
          child: _buildActionCard(
            bgColor: const Color(0xFFECFDF5),
            borderColor: const Color(0xFFD1FAE5),
            iconBgGradient: const LinearGradient(
              colors: [Color(0xFF10B981), Color(0xFF059669)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.bar_chart_rounded,
            title: 'Page\nInsights',
            subtitle: 'See\nperformance',
            onTap: () => _showInsightsModal(context),
          ),
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required Color bgColor,
    required Color borderColor,
    required LinearGradient iconBgGradient,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 124,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: iconBgGradient,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 18),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF64748B),
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. SECTION TITLE: Your Pages (6) • See All >
  // ---------------------------------------------------------------------------
  Widget _buildSectionTitle({required int count}) {
    final title = _selectedTab == PageTabFilter.discover
        ? 'Discover Pages ($count)'
        : _selectedTab == PageTabFilter.suggested
            ? 'Suggested Pages ($count)'
            : _selectedTab == PageTabFilter.liked
                ? 'Liked Pages ($count)'
                : 'Your Pages ($count)';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
            letterSpacing: -0.3,
          ),
        ),
        InkWell(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Viewing all $title')),
            );
          },
          child: Row(
            children: const [
              Text(
                'See All',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2563EB),
                ),
              ),
              SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF2563EB)),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 5. PAGE TILE
  // ---------------------------------------------------------------------------
  Widget _buildPageTile(PageItemModel page) {
    return InkWell(
      onTap: () => _openPageDetails(context, page),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 0.9),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Circular Avatar or Initials
            Stack(
              clipBehavior: Clip.none,
              children: [
                if (page.avatarUrl != null)
                  CircleAvatar(
                    radius: 28,
                    backgroundImage: NetworkImage(page.avatarUrl!),
                    backgroundColor: const Color(0xFFE2E8F0),
                  )
                else
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: page.initialsBgColor ?? const Color(0xFF2563EB),
                    child: Text(
                      page.initials ?? 'PG',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),

                // Green leaf badge if applicable
                if (page.hasLeafBadge)
                  Positioned(
                    bottom: -2,
                    right: -2,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.add, color: Colors.white, size: 10),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),

            // Content details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    page.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),

                  // Followers count • Category
                  Text(
                    '${page.followersCount}  •  ${page.category}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 4),

                  // Latest post update
                  Text(
                    page.latestPost,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF334155),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Trailing actions (••• and >)
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.more_horiz, color: Color(0xFF64748B), size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => _showPageOptionsModal(context, page),
                ),
                const SizedBox(height: 14),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. BOTTOM PROMO BANNER: Create Page
  // ---------------------------------------------------------------------------
  Widget _buildBottomPromoBanner() {
    return InkWell(
      onTap: () => _showCreatePageDialog(context),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0xFF2563EB),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.flag_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Create Page',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Show the world what you do.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF3B82F6), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: const [
            Icon(Icons.search_off_rounded, size: 48, color: Color(0xFF94A3B8)),
            SizedBox(height: 12),
            Text(
              'No pages found matching your search.',
              style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 7. BOTTOM 6-TAB NAVIGATION BAR (Home, Friends, Groups, Marketplace, Reels, Menu)
  // ---------------------------------------------------------------------------
  Widget _buildBottomNavigationBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 0.9)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // 1. Home
            _buildNavItem(
              icon: Icons.home_outlined,
              label: 'Home',
              isActive: false,
              onTap: () => Navigator.of(context).pop(),
            ),
            // 2. Friends
            _buildNavItem(
              icon: Icons.people_outline,
              label: 'Friends',
              isActive: false,
              onTap: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const FriendsScreen()),
                );
              },
            ),
            // 3. Groups
            _buildNavItem(
              icon: Icons.groups_outlined,
              label: 'Groups',
              isActive: false,
              onTap: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const GroupsScreen()),
                );
              },
            ),
            // 4. Marketplace
            _buildNavItem(
              icon: Icons.storefront_outlined,
              label: 'Marketplace',
              isActive: false,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MarketPlaceShellScreen()),
                );
              },
            ),
            // 5. Reels
            _buildNavItem(
              icon: Icons.video_library_outlined,
              label: 'Reels',
              isActive: false,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ShortsFeedScreen()),
                );
              },
            ),
            // 6. Menu / Pages / Settings
            _buildNavItem(
              icon: Icons.menu_rounded,
              label: 'Menu',
              isActive: true, // Pages falls under business & menu suite
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AppSettingsScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final color = isActive ? const Color(0xFF2563EB) : const Color(0xFF64748B);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // INTERACTIVE MODALS & ACTIONS
  // ---------------------------------------------------------------------------
  void _showCreatePageDialog(BuildContext context) {
    final nameController = TextEditingController();
    String category = 'Business';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Create New Page',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Connect with customers and grow your brand online.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Page Name',
                      labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                      hintText: 'e.g., Kisma Boutiques, Tech Central',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Select Category',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Business', 'Travel', 'Technology', 'Food & Drink', 'Community', 'Arts'].map((cat) {
                      final isSelected = category == cat;
                      return ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        selectedColor: const Color(0xFFEFF6FF),
                        backgroundColor: const Color(0xFFF8FAFC),
                        labelStyle: TextStyle(
                          color: isSelected ? const Color(0xFF2563EB) : const Color(0xFF334155),
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        side: BorderSide(
                          color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                        ),
                        onSelected: (_) => setModalState(() => category = cat),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final name = nameController.text.trim();
                        if (name.isEmpty) return;
                        Navigator.pop(ctx);

                        setState(() {
                          _yourPages.insert(
                            0,
                            PageItemModel(
                              id: 'page-${DateTime.now().millisecondsSinceEpoch}',
                              name: name,
                              initials: name.length >= 2 ? name.substring(0, 2).toUpperCase() : 'PG',
                              initialsBgColor: const Color(0xFF2563EB),
                              followersCount: '0 followers',
                              category: category,
                              latestPost: 'Latest: Welcome to our new official page! 🎉',
                            ),
                          );
                        });

                        final appState = Provider.of<AppState>(context, listen: false);
                        final token = appState.currentUser?.token;
                        if (token != null) {
                          final handle = '@${name.toLowerCase().replaceAll(RegExp(r'\s+'), '')}';
                          appState.api.createChannel(
                            token,
                            name: name,
                            handle: handle,
                            category: category,
                          );
                        }

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF10B981),
                            content: Text('Page "$name" published successfully!'),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text(
                        'Create Page',
                        style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showManageModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Manage Your Pages', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Switch profiles, manage roles, configure ads, and schedule posts.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.switch_account_rounded, color: Color(0xFF2563EB)),
                title: const Text('Switch Acting Profile'),
                subtitle: const Text('Interact as your business page'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.campaign_rounded, color: Color(0xFFE11D48)),
                title: const Text('Ad Center & Promotions'),
                subtitle: const Text('Run ads and reach new clients'),
                onTap: () => Navigator.pop(ctx),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showInsightsModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Page Insights & Analytics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Post Reach', style: TextStyle(color: Color(0xFF64748B), fontSize: 11)),
                          SizedBox(height: 4),
                          Text('148.2K', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF2563EB))),
                          SizedBox(height: 2),
                          Text('+24% this week', style: TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Page Views', style: TextStyle(color: Color(0xFF64748B), fontSize: 11)),
                          SizedBox(height: 4),
                          Text('39.5K', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF059669))),
                          SizedBox(height: 2),
                          Text('+18% engagement', style: TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPageOptionsModal(BuildContext context, PageItemModel page) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Color(0xFF0F172A)),
                title: const Text('Share Page Link'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: Color(0xFF0F172A)),
                title: const Text('Edit Page Info'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: const Icon(Icons.bar_chart_rounded, color: Color(0xFF0F172A)),
                title: const Text('View Insights'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showInsightsModal(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                title: const Text('Delete Page', style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _yourPages.removeWhere((p) => p.id == page.id));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Removed ${page.name}')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _openPageDetails(BuildContext context, PageItemModel page) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF8FAFC),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          builder: (_, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (page.avatarUrl != null)
                      CircleAvatar(
                        radius: 36,
                        backgroundImage: NetworkImage(page.avatarUrl!),
                      )
                    else
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: page.initialsBgColor ?? const Color(0xFF2563EB),
                        child: Text(
                          page.initials ?? 'PG',
                          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                        ),
                      ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            page.name,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${page.followersCount}  •  ${page.category}',
                            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add_photo_alternate_rounded, color: Colors.white, size: 18),
                        label: const Text('Publish Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          final rootCtx = this.context;
                          final postCtrl = TextEditingController();
                          Navigator.pop(ctx);
                          showDialog(
                            context: rootCtx,
                            builder: (dCtx) => AlertDialog(
                              title: Text('Publish to ${page.name}'),
                              content: TextField(
                                controller: postCtrl,
                                maxLines: 3,
                                autofocus: true,
                                decoration: const InputDecoration(
                                  hintText: 'Write an announcement or update for page followers...',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Cancel')),
                                ElevatedButton(
                                  onPressed: () {
                                    final text = postCtrl.text.trim();
                                    if (text.isEmpty) return;
                                    Navigator.pop(dCtx);
                                    if (mounted) {
                                      setState(() {
                                        final idx = _yourPages.indexWhere((p) => p.id == page.id);
                                        if (idx >= 0) {
                                          _yourPages[idx] = PageItemModel(
                                            id: page.id,
                                            name: page.name,
                                            avatarUrl: page.avatarUrl,
                                            initials: page.initials,
                                            initialsBgColor: page.initialsBgColor,
                                            followersCount: page.followersCount,
                                            category: page.category,
                                            latestPost: 'Latest: $text',
                                            hasLeafBadge: page.hasLeafBadge,
                                          );
                                        }
                                      });
                                      ScaffoldMessenger.of(rootCtx).showSnackBar(
                                        SnackBar(content: Text('Published update on ${page.name}!')),
                                      );
                                    }
                                  },
                                  child: const Text('Publish'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.settings, color: Color(0xFF2563EB), size: 18),
                      label: const Text('Manage', style: TextStyle(color: Color(0xFF2563EB))),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        side: const BorderSide(color: Color(0xFF2563EB)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showManageModal(context);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('Recent Page Updates', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified, color: Color(0xFF2563EB), size: 18),
                          const SizedBox(width: 6),
                          Text(page.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const Spacer(),
                          const Text('1d ago', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(page.latestPost, style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B))),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
