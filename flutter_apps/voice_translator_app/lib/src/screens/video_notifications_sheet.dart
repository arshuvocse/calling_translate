import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import 'full_video_player_screen.dart';

class VideoNotificationsSheet extends StatefulWidget {
  const VideoNotificationsSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const VideoNotificationsSheet(),
    );
  }

  @override
  State<VideoNotificationsSheet> createState() => _VideoNotificationsSheetState();
}

class _VideoNotificationsSheetState extends State<VideoNotificationsSheet> {
  final ApiClient _api = ApiClient();
  bool _isLoading = true;
  List<NotificationModel> _notifs = [];
  List<FullVideoModel> _latestVideos = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
    try {
      final videos = await _api.fetchVideos();
      List<NotificationModel> notifs = [];
      if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
        final res = await _api.fetchNotifications(token, category: 'Videos');
        if (res != null && res['notifications'] is List) {
          notifs = (res['notifications'] as List)
              .whereType<Map<String, dynamic>>()
              .map(NotificationModel.fromJson)
              .toList();
        }
      }
      if (mounted) {
        setState(() {
          _notifs = notifs;
          _latestVideos = videos;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> videoNotifs = [
      ..._notifs.map((n) => {
            'id': n.id,
            'title': n.title,
            'body': n.body,
            'time': 'Recently',
            'thumbnail': '',
            'isNew': !n.isRead,
            'video': null,
          }),
      if (_notifs.isEmpty)
        ..._latestVideos.take(6).map((v) => {
              'id': v.id,
              'title': 'New Video: ${v.title}',
              'body': '${v.channelName ?? v.authorName} • ${v.viewsCount} views',
              'time': v.duration,
              'thumbnail': v.thumbnailUrl,
              'isNew': false,
              'video': v,
            }),
    ];

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      padding: const EdgeInsets.only(top: 14),
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.notifications_active_rounded, color: Color(0xFF00C6FF), size: 20),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Video Notifications',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Drama series, new episodes & creator updates',
                          style: TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white60, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Divider(color: Colors.white12, height: 1),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : videoNotifs.isEmpty
                    ? const Center(
                        child: Text(
                          'No video notifications yet.',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      )
                    : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              itemCount: videoNotifs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = videoNotifs[index];
                final isNew = item['isNew'] == true;
                final linkedVideo = item['video'] as FullVideoModel?;

                return InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    if (linkedVideo != null) {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => FullVideoPlayerScreen(video: linkedVideo)),
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isNew ? const Color(0xFF1E293B) : const Color(0xFF131D31),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isNew ? const Color(0xFF00C6FF).withValues(alpha: 0.4) : Colors.white10,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            item['thumbnail']!,
                            width: 80,
                            height: 52,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item['title']!,
                                      style: TextStyle(
                                        color: isNew ? Colors.white : Colors.white70,
                                        fontSize: 12.5,
                                        fontWeight: isNew ? FontWeight.bold : FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (isNew)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF00C6FF),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item['body']!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.3),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['time']!,
                                style: const TextStyle(color: Colors.white38, fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
