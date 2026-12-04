import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets/floating_mini_player_overlay.dart';
import 'marketplace/marketplace_shell_screen.dart';
import 'friends_screen.dart';
import 'shorts_feed_screen.dart';
import 'app_settings_screen.dart';

enum GroupTabFilter { yourGroups, discover, suggested, createGroup }

class GroupItemModel {
  final String id;
  final String name;
  final String avatarUrl;
  final String membersCount;
  final bool isPublic;
  final bool isVerified;
  final String lastMessage;
  final int newPostsCount;
  final String category;

  GroupItemModel({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.membersCount,
    required this.isPublic,
    this.isVerified = false,
    required this.lastMessage,
    required this.newPostsCount,
    required this.category,
  });
}

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  GroupTabFilter _selectedTab = GroupTabFilter.yourGroups;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  // Primary list of groups matching the exact design
  final List<GroupItemModel> _yourGroups = [
    GroupItemModel(
      id: 'grp-1',
      name: 'Dreamers Community',
      avatarUrl: 'https://images.unsplash.com/photo-1517486808906-6ca8b3f04846?auto=format&fit=crop&w=300&q=80',
      membersCount: '12.4K members',
      isPublic: true,
      isVerified: true,
      lastMessage: 'Rafiq: Good morning everyone! ☀️',
      newPostsCount: 2,
      category: 'Community',
    ),
    GroupItemModel(
      id: 'grp-2',
      name: 'Photography Lovers',
      avatarUrl: 'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?auto=format&fit=crop&w=300&q=80',
      membersCount: '8.7K members',
      isPublic: true,
      isVerified: false,
      lastMessage: 'Sadia: Share your best shot 📷',
      newPostsCount: 5,
      category: 'Arts & Media',
    ),
    GroupItemModel(
      id: 'grp-3',
      name: 'Tech & Gadgets World',
      avatarUrl: 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=300&q=80',
      membersCount: '15.2K members',
      isPublic: true,
      isVerified: false,
      lastMessage: 'Hasan: iPhone 16 is amazing! 🔥',
      newPostsCount: 12,
      category: 'Technology',
    ),
    GroupItemModel(
      id: 'grp-4',
      name: 'Health & Fitness',
      avatarUrl: 'https://images.unsplash.com/photo-1518611012118-696072aa579a?auto=format&fit=crop&w=300&q=80',
      membersCount: '9.6K members',
      isPublic: true,
      isVerified: false,
      lastMessage: 'Nusrat: Morning workout done 💪',
      newPostsCount: 3,
      category: 'Fitness',
    ),
    GroupItemModel(
      id: 'grp-5',
      name: 'Foodies Paradise',
      avatarUrl: 'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=300&q=80',
      membersCount: '5.8K members',
      isPublic: false,
      isVerified: false,
      lastMessage: 'Tania: New cafe review is live! 🍕',
      newPostsCount: 7,
      category: 'Food',
    ),
  ];

  // Discover & Suggested groups
  final List<GroupItemModel> _discoverGroups = [
    GroupItemModel(
      id: 'grp-d1',
      name: 'Flutter Developers BD',
      avatarUrl: 'https://images.unsplash.com/photo-1555066931-4365d14bab8c?auto=format&fit=crop&w=300&q=80',
      membersCount: '24.1K members',
      isPublic: true,
      isVerified: true,
      lastMessage: 'Arif: Best state management in 2026? 💻',
      newPostsCount: 9,
      category: 'Programming',
    ),
    GroupItemModel(
      id: 'grp-d2',
      name: 'Backpackers Travelers Club',
      avatarUrl: 'https://images.unsplash.com/photo-1469854523086-cc02fe5d8800?auto=format&fit=crop&w=300&q=80',
      membersCount: '48.9K members',
      isPublic: true,
      isVerified: false,
      lastMessage: 'Shuvo: Sajek tour updates! ⛺',
      newPostsCount: 15,
      category: 'Travel',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadGroupsFromApi();
    });
  }

  Future<void> _loadGroupsFromApi() async {
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final token = appState.currentUser?.token;
      if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
        final results = await Future.wait([
          appState.api.fetchGroups(token),
          appState.api.discoverGroups(token),
        ]);
        final apiGroups = results[0] as List<ChatGroup>;
        final discovered = results[1] as List<Map<String, dynamic>>;
        if (!mounted) return;
        setState(() {
          for (final g in apiGroups) {
            if (!_yourGroups.any((existing) => existing.id == g.id)) {
              _yourGroups.insert(
                0,
                GroupItemModel(
                  id: g.id,
                  name: g.name,
                  avatarUrl: g.avatarUrl ?? 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=300&q=80',
                  membersCount: '${g.membersCount} members',
                  isPublic: g.isPublic,
                  isVerified: false,
                  lastMessage: (g.description != null && g.description!.isNotEmpty)
                      ? g.description!
                      : 'Welcome to this group!',
                  newPostsCount: 1,
                  category: 'Community',
                ),
              );
            }
          }
          for (final d in discovered) {
            final gid = d['id']?.toString() ?? '';
            if (gid.isNotEmpty && !_discoverGroups.any((existing) => existing.id == gid)) {
              _discoverGroups.insert(
                0,
                GroupItemModel(
                  id: gid,
                  name: d['name']?.toString() ?? 'Public Group',
                  avatarUrl: d['avatarUrl']?.toString() ?? 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=300&q=80',
                  membersCount: '${d['membersCount'] ?? 1} members',
                  isPublic: d['isPublic'] != false,
                  isVerified: false,
                  lastMessage: d['description']?.toString() ?? 'Public community group',
                  newPostsCount: 0,
                  category: 'Discover',
                ),
              );
            }
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _openGroupAdminPanel(BuildContext context, GroupItemModel group) async {
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token ?? '';
    Map<String, dynamic>? details;
    if (token.isNotEmpty && !token.startsWith('demo-') && !group.id.startsWith('grp-')) {
      details = await appState.api.fetchGroupDetails(token, group.id);
    }
    if (!context.mounted) return;
    final members = ((details?['members'] as List<dynamic>?) ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final nameCtrl = TextEditingController(text: group.name);
    final descCtrl = TextEditingController(text: details?['description']?.toString() ?? group.lastMessage);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sCtx) => StatefulBuilder(
        builder: (sCtx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(sCtx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Group Admin Panel — ${group.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Group Name', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      if (token.isNotEmpty && !token.startsWith('demo-') && !group.id.startsWith('grp-')) {
                        await appState.api.updateGroup(
                          token,
                          group.id,
                          name: nameCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                        );
                        await _loadGroupsFromApi();
                      }
                      if (sCtx.mounted) Navigator.pop(sCtx);
                    },
                    child: const Text('Save Group Info'),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Members (${members.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                if (members.isEmpty)
                  const Text('No server members loaded yet.', style: TextStyle(color: Colors.grey))
                else
                  ...members.map((m) {
                    final uid = m['userId']?.toString() ?? '';
                    final role = m['role']?.toString() ?? 'Member';
                    final isMuted = m['isMuted'] == true;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(m['displayName']?.toString() ?? uid),
                      subtitle: Text('Role: $role${isMuted ? ' • Muted' : ''}'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) async {
                          if (token.isEmpty || uid.isEmpty) return;
                          if (action == 'promote') {
                            await appState.api.updateGroupMemberRole(token, group.id, uid, role == 'Admin' ? 'Member' : 'Admin');
                          } else if (action == 'mute') {
                            await appState.api.toggleGroupMemberMute(token, group.id, uid, isMuted: !isMuted);
                          } else if (action == 'remove') {
                            await appState.api.removeGroupMember(token, group.id, uid);
                          }
                          final refreshed = await appState.api.fetchGroupDetails(token, group.id);
                          final updatedMembers = ((refreshed?['members'] as List<dynamic>?) ?? const [])
                              .whereType<Map>()
                              .map((e) => Map<String, dynamic>.from(e))
                              .toList();
                          members
                            ..clear()
                            ..addAll(updatedMembers);
                          setSheetState(() {});
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'promote', child: Text(role == 'Admin' ? 'Demote to Member' : 'Make Admin')),
                          PopupMenuItem(value: 'mute', child: Text(isMuted ? 'Unmute Member' : 'Mute Member')),
                          const PopupMenuItem(value: 'remove', child: Text('Remove from Group', style: TextStyle(color: Colors.red))),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      descCtrl.dispose();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final activeList = _selectedTab == GroupTabFilter.discover || _selectedTab == GroupTabFilter.suggested
        ? _discoverGroups
        : _yourGroups;

    final displayedGroups = query.isEmpty
        ? activeList
        : activeList.where((g) => g.name.toLowerCase().contains(query) || g.lastMessage.toLowerCase().contains(query)).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // 1. TOP HEADER (Back, Groups, Subtitle, Search, Plus)
                _buildHeader(context),

                // Search Bar when active
                if (_isSearching) _buildSearchBar(),

                // 2. HORIZONTAL TAB PILLS (Your Groups, Discover, Suggested, Create Group)
                _buildTabPills(),

                const SizedBox(height: 8),

                // 3. MAIN SCROLLABLE CONTENT
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    children: [
                      // 3 Quick Action Cards (Create Group, Find Groups, Your Invites)
                      _buildQuickActionCards(),

                      const SizedBox(height: 18),

                      // Section Title: Your Groups (12) • See All >
                      _buildSectionTitle(count: activeList.length),

                      const SizedBox(height: 12),

                      // Groups List
                      if (displayedGroups.isEmpty)
                        _buildEmptyState()
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: displayedGroups.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            return _buildGroupTile(displayedGroups[index]);
                          },
                        ),

                      const SizedBox(height: 20),

                      // Bottom Promo Banner: Groups / Communities
                      _buildPromoBanner(),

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
                  'Groups',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.4,
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  'Join • Share • Grow Together',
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
            onTap: () => _showCreateGroupDialog(context),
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
          hintText: 'Search groups, interests, posts...',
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
  // 2. TAB PILLS BAR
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
              title: 'Your Groups',
              icon: Icons.groups_rounded,
              filter: GroupTabFilter.yourGroups,
              hasActiveHighlight: true,
            ),
            const SizedBox(width: 8),
            _buildFilterPill(
              title: 'Discover',
              icon: Icons.explore_outlined,
              filter: GroupTabFilter.discover,
            ),
            const SizedBox(width: 8),
            _buildFilterPill(
              title: 'Suggested',
              icon: Icons.auto_awesome_rounded,
              filter: GroupTabFilter.suggested,
            ),
            const SizedBox(width: 8),
            _buildCreateGroupPill(),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPill({
    required String title,
    required IconData icon,
    required GroupTabFilter filter,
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

  Widget _buildCreateGroupPill() {
    return InkWell(
      onTap: () => _showCreateGroupDialog(context),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Color(0xFF10B981),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, size: 12, color: Colors.white),
            ),
            const SizedBox(width: 6),
            const Text(
              'Create Group',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. 3 QUICK ACTION CARDS (Purple, Blue, Amber)
  // ---------------------------------------------------------------------------
  Widget _buildQuickActionCards() {
    return Row(
      children: [
        // 1. Create Group (Purple)
        Expanded(
          child: _buildActionCard(
            bgColor: const Color(0xFFFAF5FF),
            borderColor: const Color(0xFFF3E8FF),
            iconBgGradient: const LinearGradient(
              colors: [Color(0xFFA855F7), Color(0xFF9333EA)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.groups_2_rounded,
            title: 'Create\nGroup',
            subtitle: 'Build your\ncommunity',
            onTap: () => _showCreateGroupDialog(context),
          ),
        ),
        const SizedBox(width: 10),

        // 2. Find Groups (Blue)
        Expanded(
          child: _buildActionCard(
            bgColor: const Color(0xFFEFF6FF),
            borderColor: const Color(0xFFDBEAFE),
            iconBgGradient: const LinearGradient(
              colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.search_rounded,
            title: 'Find\nGroups',
            subtitle: 'Explore\nnew interests',
            onTap: () {
              setState(() {
                _selectedTab = GroupTabFilter.discover;
                _isSearching = true;
              });
            },
          ),
        ),
        const SizedBox(width: 10),

        // 3. Your Invites (Amber/Yellow)
        Expanded(
          child: _buildActionCard(
            bgColor: const Color(0xFFFFFBEB),
            borderColor: const Color(0xFFFEF3C7),
            iconBgGradient: const LinearGradient(
              colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.star_rounded,
            title: 'Your\nInvites',
            subtitle: 'View\ninvitations',
            onTap: () => _showInvitesModal(context),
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
  // 4. SECTION TITLE: Your Groups (12) • See All >
  // ---------------------------------------------------------------------------
  Widget _buildSectionTitle({required int count}) {
    final title = _selectedTab == GroupTabFilter.discover
        ? 'Discover Groups ($count)'
        : _selectedTab == GroupTabFilter.suggested
            ? 'Suggested Groups ($count)'
            : 'Your Groups ($count)';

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
  // 5. GROUP TILE
  // ---------------------------------------------------------------------------
  Widget _buildGroupTile(GroupItemModel group) {
    return InkWell(
      onTap: () => _openGroupDetails(context, group),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group Avatar
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                group.avatarUrl,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 60,
                  height: 60,
                  color: const Color(0xFFE2E8F0),
                  child: const Icon(Icons.groups, color: Color(0xFF64748B)),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Content details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Group Name with optional Verified checkmark
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          group.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (group.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified, color: Color(0xFF2563EB), size: 16),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),

                  // Member count • Public / Private
                  Row(
                    children: [
                      Text(
                        group.membersCount,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      const Text(
                        '  •  ',
                        style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                      ),
                      if (!group.isPublic) ...[
                        const Icon(Icons.lock_rounded, size: 12, color: Color(0xFF64748B)),
                        const SizedBox(width: 2),
                      ],
                      Text(
                        group.isPublic ? 'Public' : 'Private',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Latest message preview
                  Text(
                    group.lastMessage,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF334155),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),

                  // Unread posts pill badge (🔵 2 new posts)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2563EB),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${group.newPostsCount} new posts',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    ),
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
                  onPressed: () => _showGroupOptionsModal(context, group),
                ),
                const SizedBox(height: 18),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. BOTTOM PROMO BANNER (Groups / Communities)
  // ---------------------------------------------------------------------------
  Widget _buildPromoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEFF6FF), Color(0xFFE0E7FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0xFF2563EB),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.groups_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Groups / Communities',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Find your people, share your passion, build your community.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF475569),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFF3B82F6), size: 22),
        ],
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
              'No groups found matching your search.',
              style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 7. BOTTOM 6-TAB NAVIGATION BAR (Home, Friends, Groups [Active], Marketplace, Reels, Menu)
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
            // 3. Groups (ACTIVE)
            _buildNavItem(
              icon: Icons.groups_rounded,
              label: 'Groups',
              isActive: true,
              onTap: () {},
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
              isActive: false,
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
  void _showCreateGroupDialog(BuildContext context) {
    final nameController = TextEditingController();
    bool isPublic = true;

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
                    'Create New Group',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Build a community around shared interests and goals.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),

                  // Group Name input
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Group Name',
                      labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                      hintText: 'e.g., Dhaka Travelers, Tech Enthusiasts',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Privacy Selector
                  const Text(
                    'Privacy Setting',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => setModalState(() => isPublic = true),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                            decoration: BoxDecoration(
                              color: isPublic ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isPublic ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                                width: isPublic ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: const [
                                Icon(Icons.public, color: Color(0xFF2563EB), size: 18),
                                SizedBox(width: 8),
                                Text('Public', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () => setModalState(() => isPublic = false),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                            decoration: BoxDecoration(
                              color: !isPublic ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: !isPublic ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                                width: !isPublic ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: const [
                                Icon(Icons.lock_rounded, color: Color(0xFF2563EB), size: 18),
                                SizedBox(width: 8),
                                Text('Private', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final name = nameController.text.trim();
                        if (name.isEmpty) return;
                        Navigator.pop(ctx);

                        setState(() {
                          _yourGroups.insert(
                            0,
                            GroupItemModel(
                              id: 'grp-${DateTime.now().millisecondsSinceEpoch}',
                              name: name,
                              avatarUrl: 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=300&q=80',
                              membersCount: '1 member',
                              isPublic: isPublic,
                              lastMessage: 'You created this group! Share the link.',
                              newPostsCount: 1,
                              category: 'Custom',
                            ),
                          );
                        });

                        final appState = Provider.of<AppState>(context, listen: false);
                        final token = appState.currentUser?.token;
                        if (token != null) {
                          appState.api.createGroup(
                            token,
                            name: name,
                            isPublic: isPublic,
                            avatarUrl: 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=300&q=80',
                          );
                        }

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF10B981),
                            content: Text('Group "$name" created successfully!'),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text(
                        'Create Group',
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

  void _showInvitesModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your Group Invites', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (inviteCtx, setInviteState) {
                  final alreadyJoined = _yourGroups.any((g) => g.name == 'Creative Designers Hub');
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundImage: NetworkImage('https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=100&q=80'),
                    ),
                    title: const Text('Kisma Begum invited you to join "Creative Designers Hub"'),
                    subtitle: Text(alreadyJoined ? 'Joined • Added to Your Groups' : '2 hours ago • 14.8K members'),
                    trailing: alreadyJoined
                        ? OutlinedButton(
                            onPressed: null,
                            style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                            child: const Text('Joined ✓', style: TextStyle(color: Color(0xFF16A34A), fontSize: 12, fontWeight: FontWeight.bold)),
                          )
                        : ElevatedButton(
                            onPressed: () {
                              setState(() {
                                if (!_yourGroups.any((g) => g.name == 'Creative Designers Hub')) {
                                  _yourGroups.insert(
                                    0,
                                    GroupItemModel(
                                      id: 'grp-invite-cdh',
                                      name: 'Creative Designers Hub',
                                      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=300&q=80',
                                      membersCount: '14.8K members',
                                      isPublic: true,
                                      lastMessage: 'You joined the group! Say hello 👋',
                                      newPostsCount: 1,
                                      category: 'Design',
                                    ),
                                  );
                                }
                              });
                              setInviteState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Joined "Creative Designers Hub"!')),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: const Text('Join', style: TextStyle(color: Colors.white, fontSize: 12)),
                          ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showGroupOptionsModal(BuildContext context, GroupItemModel group) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined, color: Color(0xFF0F172A)),
                title: const Text('Manage Notifications'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Color(0xFF0F172A)),
                title: const Text('Share Group'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: const Icon(Icons.bookmark_border_rounded, color: Color(0xFF0F172A)),
                title: const Text('Pin Group to Shortcuts'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: const Icon(Icons.exit_to_app_rounded, color: Colors.redAccent),
                title: const Text('Leave Group', style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _yourGroups.removeWhere((g) => g.id == group.id));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Left ${group.name}')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _openGroupDetails(BuildContext context, GroupItemModel group) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF8FAFC),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    group.avatarUrl,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        group.name,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                    ),
                    if (group.isVerified) const Icon(Icons.verified, color: Color(0xFF2563EB)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${group.membersCount}  •  ${group.isPublic ? "Public Group" : "Private Group"}',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add, color: Colors.white, size: 18),
                        label: const Text('Create Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                              title: Text('Post to ${group.name}'),
                              content: TextField(
                                controller: postCtrl,
                                maxLines: 3,
                                autofocus: true,
                                decoration: const InputDecoration(
                                  hintText: 'Share an update or question with group members...',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Cancel')),
                                ElevatedButton(
                                  onPressed: () async {
                                    final text = postCtrl.text.trim();
                                    if (text.isEmpty) return;
                                    Navigator.pop(dCtx);
                                    final appState = Provider.of<AppState>(rootCtx, listen: false);
                                    final token = appState.currentUser?.token ?? '';
                                    if (token.isNotEmpty && !token.startsWith('demo-') && !group.id.startsWith('grp-')) {
                                      await appState.api.createGroupPost(token, group.id, content: text);
                                    }
                                    if (mounted) {
                                      setState(() {
                                        final idx = _yourGroups.indexWhere((g) => g.id == group.id);
                                        if (idx >= 0) {
                                          _yourGroups[idx] = GroupItemModel(
                                            id: group.id,
                                            name: group.name,
                                            avatarUrl: group.avatarUrl,
                                            membersCount: group.membersCount,
                                            isPublic: group.isPublic,
                                            isVerified: group.isVerified,
                                            lastMessage: 'You: $text',
                                            newPostsCount: group.newPostsCount + 1,
                                            category: group.category,
                                          );
                                        }
                                      });
                                      ScaffoldMessenger.of(rootCtx).showSnackBar(
                                        SnackBar(content: Text('Posted to ${group.name}!')),
                                      );
                                    }
                                  },
                                  child: const Text('Post'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.admin_panel_settings_outlined, color: Color(0xFF7C3AED), size: 18),
                      label: const Text('Admin', style: TextStyle(color: Color(0xFF7C3AED))),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                        side: const BorderSide(color: Color(0xFF7C3AED)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openGroupAdminPanel(context, group);
                      },
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.share, color: Color(0xFF2563EB), size: 18),
                      label: const Text('Invite', style: TextStyle(color: Color(0xFF2563EB))),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        side: const BorderSide(color: Color(0xFF2563EB)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Invite link copied to clipboard!')),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('Recent Discussions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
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
                        children: const [
                          CircleAvatar(
                            radius: 16,
                            backgroundImage: NetworkImage('https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=100&q=80'),
                          ),
                          SizedBox(width: 8),
                          Text('Rafiqul Islam', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Spacer(),
                          Text('2h ago', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(group.lastMessage, style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B))),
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
