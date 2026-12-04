import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models.dart';
import '../../models/community_models.dart';
import '../chat_screen.dart';
import '../video_room_screen.dart';
import '../voice_room_screen.dart';
import 'community_announcements_screen.dart';
import 'community_members_screen.dart';
import 'community_settings_screen.dart';

class CommunityHomeScreen extends StatefulWidget {
  final String communityId;

  const CommunityHomeScreen({super.key, required this.communityId});

  @override
  State<CommunityHomeScreen> createState() => _CommunityHomeScreenState();
}

class _CommunityHomeScreenState extends State<CommunityHomeScreen> with SingleTickerProviderStateMixin {
  final ApiClient _api = ApiClient();
  late TabController _tabController;

  CommunityDetailModel? _community;
  List<CommunityGroupModel> _groups = [];
  List<CommunityAnnouncementModel> _announcements = [];
  Map<String, dynamic>? _activeCall;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);

    final commFuture = _api.fetchCommunityDetails(widget.communityId, token: appState.currentUser?.token);
    final grpFuture = _api.fetchCommunityGroups(widget.communityId, token: appState.currentUser?.token);
    final annFuture = _api.fetchCommunityAnnouncements(widget.communityId, token: appState.currentUser?.token);
    final callFuture = appState.currentUser?.token != null
        ? _api.fetchActiveCommunityCall(appState.currentUser!.token, widget.communityId)
        : Future.value(null);

    final results = await Future.wait([commFuture, grpFuture, annFuture, callFuture]);

    if (mounted) {
      setState(() {
        _community = results[0] as CommunityDetailModel?;
        _groups = results[1] as List<CommunityGroupModel>;
        _announcements = results[2] as List<CommunityAnnouncementModel>;
        _activeCall = results[3] as Map<String, dynamic>?;
        _isLoading = false;
      });
    }
  }

  Future<void> _launchCommunityGroupCall({required bool isVideo}) async {
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
    final commName = _community?.name ?? 'Community';
    String roomCode = 'comm-${widget.communityId}';
    if (token.isNotEmpty && !token.startsWith('demo-')) {
      final started = await _api.startCommunityCall(token, widget.communityId, isVideo: isVideo);
      if (started != null) {
        roomCode = started['roomCode']?.toString() ?? roomCode;
        if (mounted) setState(() => _activeCall = started);
      }
    }
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => isVideo
            ? VideoRoomScreen(roomName: '$commName Group Video', roomId: roomCode)
            : VoiceRoomScreen(roomName: '$commName Group Call', roomId: roomCode),
      ),
    );
  }

  void _showAddGroupSheet() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool isPub = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Add or Link Group (${_groups.length + 1}/${_community?.groupLimit ?? 15})',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Group Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(hintText: 'Enter group name', border: InputBorder.none),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Description', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: TextField(
                      controller: descCtrl,
                      decoration: const InputDecoration(hintText: 'Group topic and guidelines', border: InputBorder.none),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        if (nameCtrl.text.trim().isEmpty) return;
                        final appState = Provider.of<AppState>(context, listen: false);
                        final sm = ScaffoldMessenger.of(context);
                        final newGrp = await _api.addGroupToCommunity(
                          communityId: widget.communityId,
                          groupName: nameCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                          isPublic: isPub,
                          token: appState.currentUser?.token,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (!mounted) return;
                        if (newGrp != null) {
                          setState(() => _groups.add(newGrp));
                          sm.showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFF16A34A),
                              content: Text('Group "${newGrp.groupName}" added!'),
                            ),
                          );
                        } else {
                          sm.showSnackBar(
                            const SnackBar(
                              backgroundColor: Color(0xFFDC2626),
                              content: Text('Cannot exceed maximum groups limit (max 15).'),
                            ),
                          );
                        }
                      },
                      child: const Text('Add Group to Community', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: Color(0xFF2563EB))),
      );
    }

    final comm = _community;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: 220,
              pinned: true,
              backgroundColor: const Color(0xFF0F172A),
              leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Colors.white),
                ),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.more_horiz_rounded, size: 20, color: Colors.white),
                  ),
                  onPressed: () {
                    if (comm != null) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CommunitySettingsScreen(community: comm),
                        ),
                      );
                    }
                  },
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      comm?.coverImageUrl ??
                          'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1200&q=80',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1E293B)),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.3),
                            Colors.black.withValues(alpha: 0.75),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      bottom: 16,
                      right: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            comm?.name ?? 'Travelers United',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_groups.length} groups • ${_formatCount(comm?.totalMembersCount ?? 8420)} members',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Action Buttons: Invite & Share (Screen 11)
            SliverToBoxAdapter(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Community invite link copied to clipboard!')),
                          );
                        },
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                        label: const Text('Invite', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        onPressed: () => _launchCommunityGroupCall(isVideo: false),
                        icon: const Icon(Icons.call_rounded, size: 16),
                        label: Text(
                          _activeCall != null ? 'Join Call' : 'Voice Call',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7C3AED),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        onPressed: () => _launchCommunityGroupCall(isVideo: true),
                        icon: const Icon(Icons.videocam_rounded, size: 16),
                        label: const Text('Video Call', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Share Community',
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFF1F5F9),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Sharing community profile...')),
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 18, color: Color(0xFF0F172A)),
                    ),
                  ],
                ),
              ),
            ),

            // Tab Bar: Groups, Media, Files, Members (Screen 11)
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverTabBarDelegate(
                TabBar(
                  controller: _tabController,
                  labelColor: const Color(0xFF2563EB),
                  unselectedLabelColor: const Color(0xFF64748B),
                  indicatorColor: const Color(0xFF2563EB),
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                  tabs: const [
                    Tab(text: 'Groups'),
                    Tab(text: 'Media'),
                    Tab(text: 'Files'),
                    Tab(text: 'Members'),
                  ],
                ),
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Groups & Pinned Announcement (Screens 10 & 11)
            _buildGroupsTab(),

            // Tab 2: Media
            _buildMediaTab(),

            // Tab 3: Files
            _buildFilesTab(),

            // Tab 4: Members (Screen 12 preview)
            _buildMembersPreviewTab(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: GROUPS TAB
  // ---------------------------------------------------------------------------
  Widget _buildGroupsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Community Announcement Pinned Card (Screens 11 & 14)
        if (_announcements.isNotEmpty) ...[
          _buildAnnouncementCard(_announcements.first),
          const SizedBox(height: 20),
        ],

        // Groups Header & Action
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Community Groups (${_groups.length}/${_community?.groupLimit ?? 15})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            TextButton.icon(
              onPressed: _showAddGroupSheet,
              icon: const Icon(Icons.add_rounded, size: 16, color: Color(0xFF2563EB)),
              label: const Text('Add Group', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // List of 10-15 Groups (Screen 10)
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _groups.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, idx) {
            final grp = _groups[idx];
            return _buildGroupTile(grp, idx + 1);
          },
        ),

        const SizedBox(height: 24),

        // Bottom Add/Link Group Button (Screen 8)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEFF6FF),
              foregroundColor: const Color(0xFF2563EB),
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFBFDBFE)),
              ),
            ),
            onPressed: _showAddGroupSheet,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('+ Add or Link Group', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),

        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildAnnouncementCard(CommunityAnnouncementModel a) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    a.authorAvatar ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200',
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.account_circle, size: 40),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            a.authorName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              a.authorRole,
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text('Community Announcement • Just now', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CommunityAnnouncementsScreen(communityId: widget.communityId),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              a.content,
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155), height: 1.4),
            ),
          ),
          if (a.imageUrl != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
              child: Image.network(
                a.imageUrl!,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox(),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.favorite_rounded, color: Color(0xFFEF4444), size: 16),
                const SizedBox(width: 4),
                Text('${a.heartsCount}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                const SizedBox(width: 14),
                const Icon(Icons.thumb_up_rounded, color: Color(0xFF2563EB), size: 16),
                const SizedBox(width: 4),
                Text('${a.likesCount}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                const SizedBox(width: 14),
                const Icon(Icons.mode_comment_outlined, color: Color(0xFF64748B), size: 16),
                const SizedBox(width: 4),
                Text('${a.commentsCount}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupTile(CommunityGroupModel grp, int number) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ListTile(
        onTap: () {
          // Open Group Chat
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ChatScreen(
                remoteUser: AppUser(
                  id: grp.id,
                  displayName: grp.groupName,
                  email: '${grp.id}@community.skayhigh.com',
                  preferredSourceLanguage: 'bn-BD',
                  preferredTargetLanguage: 'en-US',
                  avatarUrl: grp.iconUrl,
                  username: grp.groupName.toLowerCase().replaceAll(' ', '_'),
                ),
              ),
            ),
          );
        },
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              '$number',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
            ),
          ),
        ),
        title: Text(
          grp.groupName,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        subtitle: Text(
          '${_formatCount(grp.membersCount)} members • ${grp.isPublic ? "Public" : "Private"}',
          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        trailing: const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: Color(0xFF2563EB)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      ),
    );
  }

  Widget _buildMediaTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.photo_library_outlined, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          const Text('Community Shared Photos & Videos', style: TextStyle(color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  Widget _buildFilesTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_open_rounded, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          const Text('Community Documents & Guides', style: TextStyle(color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  Widget _buildMembersPreviewTab() {
    return CommunityMembersScreen(communityId: widget.communityId, embedded: true);
  }

  String _formatCount(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count.toString();
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _SliverTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: Colors.white, child: tabBar);
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) => false;
}

