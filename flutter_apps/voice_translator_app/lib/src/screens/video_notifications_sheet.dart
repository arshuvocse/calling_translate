import 'package:flutter/material.dart';
import '../models.dart';
import 'full_video_player_screen.dart';

class VideoNotificationsSheet extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> videoNotifs = [
      {
        'id': 'vn-1',
        'title': 'New Episode Released 🎬',
        'body': 'Drama Hub uploaded "Money Rules the World | Episode 7". Watch the premiere now!',
        'time': '10 mins ago',
        'thumbnail': 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80',
        'isNew': true,
        'videoTitle': 'Money Rules the World | Episode 7',
      },
      {
        'id': 'vn-2',
        'title': '50K Views Milestone Reached 🎉',
        'body': 'Your video "Money Rules the World | Episode 6" has crossed 50,000 views!',
        'time': '1 hour ago',
        'thumbnail': 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=800&q=80',
        'isNew': true,
        'videoTitle': 'Money Rules the World | Episode 6',
      },
      {
        'id': 'vn-3',
        'title': 'New Comment on Your Video 💬',
        'body': 'Tanzin Ahmed commented: "Incredible cinematography and thrilling storyline!"',
        'time': '3 hours ago',
        'thumbnail': 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80',
        'isNew': false,
        'videoTitle': 'Money Rules the World | Episode 5',
      },
      {
        'id': 'vn-4',
        'title': 'Live Premiere Alert 🔴',
        'body': 'Drama Hub is premiering "Money Rules the World | Episode 8" live tonight at 8 PM.',
        'time': '5 hours ago',
        'thumbnail': 'https://images.unsplash.com/photo-1475721027785-f74eccf877e2?auto=format&fit=crop&w=800&q=80',
        'isNew': false,
        'videoTitle': 'Money Rules the World | Episode 8',
      },
      {
        'id': 'vn-5',
        'title': 'Continue Watching Reminder ⏱️',
        'body': 'You finished Episode 1 of "Money Rules the World". Ready for Episode 2?',
        'time': '1 day ago',
        'thumbnail': 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=800&q=80',
        'isNew': false,
        'videoTitle': 'Money Rules the World | Episode 2',
      },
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
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              itemCount: videoNotifs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = videoNotifs[index];
                final isNew = item['isNew'] == true;

                return InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    final sampleVid = FullVideoModel(
                      id: 'notif-vid-$index',
                      authorId: 'creator-drama-hub',
                      authorName: 'Drama Hub',
                      authorAvatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
                      channelName: 'Drama Hub',
                      title: item['videoTitle']?.toString() ?? 'Money Rules the World | New Episode',
                      description: item['body']?.toString() ?? '',
                      category: 'Drama',
                      videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
                      thumbnailUrl: item['thumbnail']?.toString() ?? 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80',
                      duration: '18:42',
                      viewsCount: 1200000,
                      likesCount: 125000,
                      commentsCount: 3200,
                      sharesCount: 1400,
                      createdAt: DateTime.now(),
                      seriesName: 'Money Rules the World',
                      episodeNumber: index + 1,
                    );

                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => FullVideoPlayerScreen(video: sampleVid)),
                    );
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
