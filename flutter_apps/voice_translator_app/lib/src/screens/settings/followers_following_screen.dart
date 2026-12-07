import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../theme/app_theme.dart';

class FollowersFollowingScreen extends StatefulWidget {
  final int initialTabIndex;

  const FollowersFollowingScreen({super.key, this.initialTabIndex = 0});

  @override
  State<FollowersFollowingScreen> createState() => _FollowersFollowingScreenState();
}

class _UserConnection {
  final String id;
  final String name;
  final String handle;
  final String? avatarUrl;
  bool isFollowing;

  _UserConnection({
    required this.id,
    required this.name,
    required this.handle,
    this.avatarUrl,
    required this.isFollowing,
  });
}

class _FollowersFollowingScreenState extends State<FollowersFollowingScreen> with SingleTickerProviderStateMixin {
  final ApiClient _api = ApiClient();
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isLoading = true;
  String _sortMode = 'recent';

  List<_UserConnection> _followers = [];
  List<_UserConnection> _following = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadConnections();
  }

  Future<void> _loadConnections() async {
    setState(() => _isLoading = true);
    final appState = context.read<AppState>();
    final token = appState.currentUser?.token;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      final results = await Future.wait([
        _api.fetchFollowers(token),
        _api.fetchFollowing(token),
      ]);
      if (mounted) {
        setState(() {
          _followers = results[0]
              .map((m) => _UserConnection(
                    id: m['id']?.toString() ?? '',
                    name: m['displayName']?.toString() ?? 'User',
                    handle: m['username']?.toString() ?? '@user',
                    avatarUrl: m['avatarUrl']?.toString(),
                    isFollowing: m['isFollowingBack'] == true,
                  ))
              .toList();
          _following = results[1]
              .map((m) => _UserConnection(
                    id: m['id']?.toString() ?? '',
                    name: m['displayName']?.toString() ?? 'User',
                    handle: m['username']?.toString() ?? '@user',
                    avatarUrl: m['avatarUrl']?.toString(),
                    isFollowing: true,
                  ))
              .toList();
          _isLoading = false;
        });
      }
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleFollowUser(_UserConnection user) async {
    final token = context.read<AppState>().currentUser?.token;
    if (user.isFollowing) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.cardBg(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Stop Supporting ${user.name}?',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimary(context)),
          ),
          content: Text(
            'Their posts and videos will no longer be prioritized in your support feed.',
            style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary(context))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                if (token == null || token.isEmpty || token.startsWith('demo-')) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please sign in to update connections.')),
                  );
                  return;
                }
                final ok = await _api.toggleFollowUser(token, user.id);
                if (!mounted) return;
                if (!ok) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to update support status. Please try again.'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                  return;
                }
                setState(() {
                  user.isFollowing = false;
                  _following.removeWhere((item) => item.id == user.id);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Stopped supporting ${user.name}'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Stop Supporting', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } else {
      if (token == null || token.isEmpty || token.startsWith('demo-')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to support creators.')),
        );
        return;
      }
      final ok = await _api.toggleFollowUser(token, user.id);
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update support status. Please try again.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
      setState(() {
        user.isFollowing = true;
        if (!_following.any((f) => f.id == user.id)) {
          _following.add(user);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Supporting ${user.name}!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  void _removeFollower(_UserConnection user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Remove supporter ${user.name}?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimary(context)),
        ),
        content: Text(
          'SkayHigh won\'t notify ${user.name} that they were removed from your supporters.',
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary(context))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _followers.removeWhere((item) => item.id == user.id);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${user.name} removed from your supporters')),
              );
            },
            child: const Text('Remove', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openManageFollowersSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.cardBg(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.cardBorderColor(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Manage Connections',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
            ),
            const SizedBox(height: 14),
            ListTile(
              leading: const Icon(Icons.people_outline, color: Color(0xFF2563EB)),
              title: Text('Sort by: Default (Most Recent)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
              trailing: _sortMode == 'recent' ? const Icon(Icons.check, color: Color(0xFF2563EB), size: 20) : null,
              onTap: () {
                setState(() => _sortMode = 'recent');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: Icon(Icons.sort_by_alpha, color: AppTheme.textSecondary(context)),
              title: Text('Sort by: Name (A - Z)', style: TextStyle(fontSize: 14, color: AppTheme.textPrimary(context))),
              trailing: _sortMode == 'alpha' ? const Icon(Icons.check, color: Color(0xFF2563EB), size: 20) : null,
              onTap: () {
                setState(() {
                  _sortMode = 'alpha';
                  _followers.sort((a, b) => a.name.compareTo(b.name));
                  _following.sort((a, b) => a.name.compareTo(b.name));
                });
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.cardBg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.textPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Supporters & Supporting',
          style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.tune, color: AppTheme.textSecondary(context)),
            onPressed: _openManageFollowersSheet,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: AppTheme.cardBg(context),
            child: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFF2563EB),
              indicatorWeight: 3,
              labelColor: const Color(0xFF2563EB),
              unselectedLabelColor: AppTheme.textSecondary(context),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: [
                Tab(text: '${_followers.length} Supporters'),
                Tab(text: '${_following.length} Supporting'),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: AppTheme.cardBg(context),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: AppTheme.textPrimary(context)),
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: _tabController.index == 0 ? 'Search supporters' : 'Search supporting accounts',
                hintStyle: TextStyle(color: AppTheme.textMuted(context), fontSize: 14),
                prefixIcon: Icon(Icons.search, color: AppTheme.textMuted(context), size: 20),
                filled: true,
                fillColor: AppTheme.surfaceElevated(context),
                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ),
          Divider(height: 1, color: AppTheme.cardBorderColor(context)),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildUserList(_followers, isFollowersTab: true),
                      _buildUserList(_following, isFollowersTab: false),
                    ],
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              border: Border(top: BorderSide(color: AppTheme.cardBorderColor(context))),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppTheme.cardBorderColor(context)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _openManageFollowersSheet,
                icon: Icon(Icons.manage_accounts_outlined, color: AppTheme.textPrimary(context), size: 18),
                label: Text(
                  'Manage Supporters',
                  style: TextStyle(color: AppTheme.textPrimary(context), fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserList(List<_UserConnection> users, {required bool isFollowersTab}) {
    final filtered = users.where((u) {
      return u.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.handle.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: AppTheme.surfaceElevated(context), shape: BoxShape.circle),
              child: Icon(Icons.people_outline, color: AppTheme.textMuted(context), size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              isFollowersTab ? 'No supporters found' : 'Not supporting any accounts yet',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppTheme.textPrimary(context)),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadConnections,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: filtered.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (ctx, index) {
          final user = filtered[index];
          final av = user.avatarUrl?.trim() ?? '';
          final hasAv = av.isNotEmpty;
          final initial = user.name.trim().isNotEmpty ? user.name.trim()[0].toUpperCase() : 'U';
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.cardBorderColor(context)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppTheme.cosmicAccentPurple.withValues(alpha: 0.2),
                  backgroundImage: hasAv ? NetworkImage(av) : null,
                  child: !hasAv
                      ? Text(initial, style: const TextStyle(color: AppTheme.cosmicAccentPurple, fontWeight: FontWeight.bold))
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary(context)),
                      ),
                      const SizedBox(height: 2),
                      Text(user.handle, style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 12)),
                    ],
                  ),
                ),
                if (isFollowersTab) ...[
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppTheme.cardBorderColor(context)),
                      backgroundColor: AppTheme.surfaceElevated(context),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    ),
                    onPressed: () => _removeFollower(user),
                    child: Text('Remove', style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 6),
                ],
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: user.isFollowing ? AppTheme.surfaceElevated(context) : const Color(0xFFDC2626),
                    foregroundColor: user.isFollowing ? AppTheme.textPrimary(context) : Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  ),
                  onPressed: () => _toggleFollowUser(user),
                  child: Text(
                    user.isFollowing ? 'Supporting' : 'Support',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: user.isFollowing ? AppTheme.textPrimary(context) : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
