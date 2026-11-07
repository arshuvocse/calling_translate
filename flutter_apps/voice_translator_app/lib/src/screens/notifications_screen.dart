import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final ApiClient _api = ApiClient();
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token != null) {
      final res = await _api.fetchNotifications(token, category: _selectedCategory);
      if (res != null && mounted) {
        final list = (res['notifications'] as List<dynamic>?)?.map((x) => NotificationModel.fromJson(x as Map<String, dynamic>)).toList() ?? [];
        setState(() {
          _notifications = list;
          _isLoading = false;
        });
        return;
      }
    }

    // Fallback sample notifications
    if (mounted) {
      setState(() {
        _notifications = [
          NotificationModel(
            id: 'n1',
            userId: 'me',
            actorName: 'Ayesha Khan',
            actorAvatar: 'https://i.pravatar.cc/150?img=5',
            type: 'Like',
            category: 'Social',
            title: 'New Reaction',
            body: 'Ayesha reacted Love ❤️ to your post: "Living across languages with Voice Translator 🌌"',
            isRead: false,
            createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
          ),
          NotificationModel(
            id: 'n2',
            userId: 'me',
            actorName: 'Shuvo Travels Live',
            actorAvatar: 'https://i.pravatar.cc/150?img=12',
            type: 'Live',
            category: 'Live',
            title: '🔴 Live Now',
            body: 'Shuvo Travels Live is broadcasting with real-time audio translation!',
            isRead: false,
            createdAt: DateTime.now().subtract(const Duration(hours: 1)),
          ),
        ];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicCardBg,
        elevation: 0,
        title: const Text('Notifications', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all, color: AppTheme.cosmicAccentCyan),
            tooltip: 'Mark All Read',
            onPressed: () async {
              final token = appState.currentUser?.token;
              if (token != null) await _api.markAllNotificationsRead(token);
              setState(() {
                for (var n in _notifications) {
                  n.isRead = true;
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips: All, Social, Live, Videos, System
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Social', 'Live', 'Videos', 'System'].map((cat) {
                  final isSel = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat, style: TextStyle(color: isSel ? Colors.white : Colors.white60, fontSize: 12)),
                      selected: isSel,
                      selectedColor: AppTheme.cosmicAccentPurple,
                      backgroundColor: AppTheme.cosmicCardBg,
                      onSelected: (val) {
                        setState(() => _selectedCategory = cat);
                        _loadNotifications();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.cosmicAccentPurple))
                : _notifications.isEmpty
                    ? const Center(child: Text('No notifications right now.', style: TextStyle(color: Colors.white54, fontSize: 12)))
                    : ListView.builder(
                        itemCount: _notifications.length,
                        itemBuilder: (context, index) {
                          final n = _notifications[index];
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: n.isRead ? AppTheme.cosmicCardBg : AppTheme.cosmicCardBg.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: n.isRead ? AppTheme.cosmicCardBorder : AppTheme.cosmicAccentPurple.withValues(alpha: 0.5)),
                            ),
                            child: ListTile(
                              leading: Stack(
                                children: [
                                  CircleAvatar(radius: 20, backgroundImage: NetworkImage(n.actorAvatar ?? 'https://i.pravatar.cc/150')),
                                  if (!n.isRead)
                                    const Positioned(
                                      top: 0,
                                      right: 0,
                                      child: CircleAvatar(radius: 4, backgroundColor: Colors.redAccent),
                                    ),
                                ],
                              ),
                              title: Text(n.title, style: TextStyle(color: Colors.white, fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold, fontSize: 13)),
                              subtitle: Text(n.body, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                              trailing: Text('${DateTime.now().difference(n.createdAt).inMinutes}m ago', style: const TextStyle(color: Colors.white38, fontSize: 10)),
                              onTap: () async {
                                setState(() => n.isRead = true);
                                final token = appState.currentUser?.token;
                                if (token != null) await _api.markNotificationAsRead(token, n.id);
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
