import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../theme/app_theme.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUserItem {
  final String id;
  final String name;
  final String handle;
  final String? avatarUrl;

  _BlockedUserItem({
    required this.id,
    required this.name,
    required this.handle,
    this.avatarUrl,
  });
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  final ApiClient _api = ApiClient();
  List<_BlockedUserItem> _blockedUsers = [];
  List<_BlockedUserItem> _suggestedToBlock = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBlockedUsers();
  }

  Future<void> _loadBlockedUsers() async {
    setState(() => _isLoading = true);
    final appState = context.read<AppState>();
    final token = appState.currentUser?.token;

    final List<_BlockedUserItem> loadedBlocked = [];
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      final raw = await _api.fetchBlockedUsers(token);
      for (final item in raw) {
        loadedBlocked.add(_BlockedUserItem(
          id: item['id']?.toString() ?? '',
          name: item['displayName']?.toString() ?? 'User',
          handle: item['username']?.toString() ?? '@user',
          avatarUrl: item['avatarUrl']?.toString(),
        ));
      }
    }

    final blockedIds = loadedBlocked.map((b) => b.id).toSet();
    final myId = appState.currentUser?.userId;
    final candidates = appState.users
        .where((u) => u.id != myId && !blockedIds.contains(u.id))
        .map((u) => _BlockedUserItem(
              id: u.id,
              name: u.displayName,
              handle: u.username ?? '@${u.displayName.toLowerCase().replaceAll(' ', '')}',
              avatarUrl: u.avatarUrl,
            ))
        .toList();

    if (mounted) {
      setState(() {
        _blockedUsers = loadedBlocked;
        _suggestedToBlock = candidates;
        _isLoading = false;
      });
    }
  }

  Widget _buildAvatar(_BlockedUserItem user, {double radius = 22}) {
    final url = user.avatarUrl?.trim() ?? '';
    final hasImage = url.isNotEmpty;
    final initial = user.name.trim().isNotEmpty ? user.name.trim()[0].toUpperCase() : 'U';
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.cosmicAccentPurple.withValues(alpha: 0.2),
      backgroundImage: hasImage ? NetworkImage(url) : null,
      child: !hasImage
          ? Text(
              initial,
              style: const TextStyle(color: AppTheme.cosmicAccentPurple, fontWeight: FontWeight.bold),
            )
          : null,
    );
  }

  void _unblockUser(_BlockedUserItem user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Unblock ${user.name}?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
          ),
        ),
        content: Text(
          '${user.name} will now be able to see your posts, follow you, and send messages on SkayHigh.',
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary(context), fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final token = context.read<AppState>().currentUser?.token;
              if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                final ok = await _api.toggleBlockUser(token, user.id);
                if (!ok && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to unblock user'), backgroundColor: Colors.redAccent),
                  );
                  return;
                }
              }
              if (!mounted) return;
              setState(() {
                _blockedUsers.removeWhere((item) => item.id == user.id);
                _suggestedToBlock.insert(0, user);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${user.name} has been unblocked'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppTheme.onlineGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
            child: const Text('Unblock', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openBlockSomeoneSheet() {
    String searchQuery = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filtered = _suggestedToBlock.where((u) {
              return u.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
                  u.handle.toLowerCase().contains(searchQuery.toLowerCase());
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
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
                    'Block Someone',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    style: TextStyle(color: AppTheme.textPrimary(context)),
                    onChanged: (val) {
                      setSheetState(() => searchQuery = val);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search by name or username',
                      hintStyle: TextStyle(color: AppTheme.textMuted(context), fontSize: 14),
                      prefixIcon: Icon(Icons.search, color: AppTheme.textMuted(context)),
                      filled: true,
                      fillColor: AppTheme.surfaceElevated(context),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'People',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              'No users found',
                              style: TextStyle(color: AppTheme.textMuted(context)),
                            ),
                          )
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                            itemBuilder: (ctx, index) {
                              final user = filtered[index];
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    _buildAvatar(user),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            user.name,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 15,
                                              color: AppTheme.textPrimary(context),
                                            ),
                                          ),
                                          Text(
                                            user.handle,
                                            style: TextStyle(
                                              color: AppTheme.textSecondary(context),
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF2563EB),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      onPressed: () {
                                        Navigator.pop(sheetCtx);
                                        _confirmBlockUser(user);
                                      },
                                      child: const Text(
                                        'Block',
                                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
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

  void _confirmBlockUser(_BlockedUserItem user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Block ${user.name}?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
          ),
        ),
        content: Text(
          '${user.name} will no longer be able to see your posts, contact you, or find your profile on SkayHigh.',
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary(context), fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final token = context.read<AppState>().currentUser?.token;
              if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                final ok = await _api.toggleBlockUser(token, user.id);
                if (!ok && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to block user'), backgroundColor: Colors.redAccent),
                  );
                  return;
                }
              }
              if (!mounted) return;
              setState(() {
                _suggestedToBlock.removeWhere((item) => item.id == user.id);
                _blockedUsers.add(user);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${user.name} has been blocked'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: const Color(0xFFEF4444),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
            child: const Text('Block', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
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
          'Blocked Users',
          style: TextStyle(
            color: AppTheme.textPrimary(context),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.cardBorderColor(context), height: 1),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadBlockedUsers,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      children: [
                        Text(
                          'Blocked People',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Once you block someone, that person can no longer see things you post on your timeline, tag you, invite you to events or groups, start a conversation with you, or add you as a friend.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary(context),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_blockedUsers.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                            alignment: Alignment.center,
                            child: Column(
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceElevated(context),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.block, color: AppTheme.textMuted(context), size: 30),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'No blocked users',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'You haven\'t blocked anyone yet.',
                                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: AppTheme.cardBg(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.cardBorderColor(context)),
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _blockedUsers.length,
                              separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                              itemBuilder: (ctx, index) {
                                final user = _blockedUsers[index];
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Row(
                                    children: [
                                      _buildAvatar(user),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              user.name,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                                color: AppTheme.textPrimary(context),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              user.handle,
                                              style: TextStyle(
                                                color: AppTheme.textSecondary(context),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(color: Color(0xFF93C5FD)),
                                          backgroundColor: const Color(0xFFEFF6FF),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        ),
                                        onPressed: () => _unblockUser(user),
                                        child: const Text(
                                          'Unblock',
                                          style: TextStyle(
                                            color: Color(0xFF2563EB),
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              border: Border(top: BorderSide(color: AppTheme.cardBorderColor(context))),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _openBlockSomeoneSheet,
                icon: const Icon(Icons.person_add_disabled_outlined, color: Colors.white, size: 20),
                label: const Text(
                  'Block Someone',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
