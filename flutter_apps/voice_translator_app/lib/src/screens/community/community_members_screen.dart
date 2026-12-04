import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models/community_models.dart';

class CommunityMembersScreen extends StatefulWidget {
  final String communityId;
  final int initialTabIndex;
  final bool embedded;

  const CommunityMembersScreen({
    super.key,
    required this.communityId,
    this.initialTabIndex = 0,
    this.embedded = false,
  });

  @override
  State<CommunityMembersScreen> createState() => _CommunityMembersScreenState();
}

class _CommunityMembersScreenState extends State<CommunityMembersScreen> with SingleTickerProviderStateMixin {
  final ApiClient _api = ApiClient();
  late TabController _tabController;
  List<CommunityMemberModel> _allMembers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.initialTabIndex);
    _loadMembers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final list = await _api.fetchCommunityMembers(widget.communityId, roleFilter: 'All', token: appState.currentUser?.token);
    if (mounted) {
      setState(() {
        _allMembers = list;
        _isLoading = false;
      });
    }
  }

  void _showAddAdminDialog() {
    final nonAdmins = _allMembers.where((m) => m.role == 'Member').toList();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Admin', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              const SizedBox(height: 6),
              const Text('Promote a trusted community member to Admin role.', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
              const SizedBox(height: 16),
              if (nonAdmins.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('All current members are already admins or moderators.')),
                )
              else
                ...nonAdmins.map((m) {
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage: NetworkImage(m.avatarUrl ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200'),
                    ),
                    title: Text(m.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        elevation: 0,
                      ),
                      onPressed: () async {
                        final appState = Provider.of<AppState>(context, listen: false);
                        await _api.toggleCommunityAdmin(
                          communityId: widget.communityId,
                          userId: m.userId,
                          makeAdmin: true,
                          token: appState.currentUser?.token,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (!mounted) return;
                        _loadMembers();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF16A34A),
                            content: Text('${m.displayName} has been promoted to Admin!'),
                          ),
                        );
                      },
                      child: const Text('Make Admin'),
                    ),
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
    final admins = _allMembers.where((m) => m.role == 'Creator' || m.role == 'Admin').toList();
    final moderators = _allMembers.where((m) => m.role == 'Moderator').toList();

    final content = Column(
      children: [
        // Tab Bar: All Members | Admins | Moderators (Screen 12)
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: const Color(0xFF2563EB),
            unselectedLabelColor: const Color(0xFF64748B),
            indicatorColor: const Color(0xFF2563EB),
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
            tabs: [
              Tab(text: 'All Members (${_allMembers.length})'),
              Tab(text: 'Admins (${admins.length})'),
              Tab(text: 'Moderators (${moderators.length})'),
            ],
          ),
        ),

        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB)))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    // Tab 1: All Members
                    _buildMemberList(_allMembers, showAddAdmin: false),

                    // Tab 2: Admins (Screen 13)
                    _buildMemberList(admins, showAddAdmin: true),

                    // Tab 3: Moderators
                    _buildMemberList(moderators, showAddAdmin: false),
                  ],
                ),
        ),
      ],
    );

    if (widget.embedded) {
      return content;
    }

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
          'Community Members',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
      ),
      body: content,
    );
  }

  Widget _buildMemberList(List<CommunityMemberModel> list, {required bool showAddAdmin}) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off_rounded, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 10),
            const Text('No members in this category', style: TextStyle(color: Color(0xFF64748B))),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (showAddAdmin) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              onPressed: _showAddAdminDialog,
              icon: const Icon(Icons.person_add_rounded, size: 18),
              label: const Text('Add Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ),
          const SizedBox(height: 16),
        ],

        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1, indent: 64, endIndent: 16, color: Color(0xFFF1F5F9)),
            itemBuilder: (context, index) {
              final m = list[index];
              return _buildMemberTile(m);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMemberTile(CommunityMemberModel m) {
    final isCreator = m.role == 'Creator';
    final isAdmin = m.role == 'Admin';

    return ListTile(
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundImage: NetworkImage(
              m.avatarUrl ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200',
            ),
          ),
          if (m.isOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
      title: Row(
        children: [
          Text(
            m.displayName,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
          ),
          if (isCreator) ...[
            const SizedBox(width: 4),
            const Text('👑', style: TextStyle(fontSize: 14)),
          ],
        ],
      ),
      subtitle: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            decoration: BoxDecoration(
              color: isCreator
                  ? const Color(0xFFFEF3C7)
                  : (isAdmin ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              m.role,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: isCreator
                    ? const Color(0xFFB45309)
                    : (isAdmin ? const Color(0xFF1D4ED8) : const Color(0xFF64748B)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            m.isOnline ? 'Online' : 'Offline',
            style: TextStyle(
              fontSize: 11,
              color: m.isOnline ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
              fontWeight: m.isOnline ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
      trailing: isCreator
          ? null
          : PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 18, color: Color(0xFF94A3B8)),
              onSelected: (action) async {
                final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                if (token.isEmpty || token.startsWith('demo-')) return;
                if (action == 'toggle_admin') {
                  await _api.toggleCommunityAdmin(
                    communityId: widget.communityId,
                    userId: m.userId,
                    makeAdmin: !isAdmin,
                    token: token,
                  );
                  await _loadMembers();
                } else if (action == 'remove') {
                  final ok = await _api.removeCommunityMember(token, widget.communityId, m.userId);
                  if (ok) await _loadMembers();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'toggle_admin',
                  child: Text(isAdmin ? 'Remove Admin Role' : 'Promote to Admin'),
                ),
                const PopupMenuItem(
                  value: 'remove',
                  child: Text('Remove Member', style: TextStyle(color: Colors.redAccent)),
                ),
              ],
            ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}

