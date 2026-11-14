import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../services/floating_video_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_mini_player_overlay.dart';
import 'create_unified_post_screen.dart';
import 'video_notifications_sheet.dart';
import 'user_profile_screen.dart';
import '../widgets/moodko_bird_logo.dart';
import 'full_video_player_screen.dart';

class VideoFeedScreen extends StatefulWidget {
  const VideoFeedScreen({super.key});

  @override
  State<VideoFeedScreen> createState() => _VideoFeedScreenState();
}

class _VideoFeedScreenState extends State<VideoFeedScreen> {
  bool _isGridView = true; // True for 2-column Grid (matching user screenshot), false for 16:9 YouTube Feed
  int _subCategoryIndex = 0;
  final ApiClient _apiClient = ApiClient();
  bool _isLoading = false;

  final Set<String> _followedChannels = {'Ahmad Tech TV', 'Bangla Natok Series', 'Independent Television', 'Drama Hub'};
  final Map<String, String> _channelBellSettings = {
    'Ahmad Tech TV': 'ALL',
    'Bangla Natok Series': 'ALL',
    'Independent Television': 'ALL',
    'Drama Hub': 'ALL',
  };
  String _videoSearchQuery = '';
  final TextEditingController _videoSearchController = TextEditingController();

  void _toggleFollowChannel(String author) {
    setState(() {
      if (_followedChannels.contains(author)) {
        _followedChannels.remove(author);
        _channelBellSettings.remove(author);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unsubscribed from $author')),
        );
      } else {
        _followedChannels.add(author);
        _channelBellSettings[author] = 'PERSONALIZED';
        _syncBellPreference(author, 'PERSONALIZED');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF2563EB),
            content: Text('Subscribed to $author! Tap the Bell icon (🔔) to receive automatic notifications for every new video.'),
          ),
        );
      }
    });
  }

  void _onTapBellIcon(String author) {
    setState(() {
      _followedChannels.add(author);
      _channelBellSettings[author] = 'ALL';
    });
    _syncBellPreference(author, 'ALL');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF10B981),
        content: Text('🔔 Automatic notifications enabled! You will receive notifications for every new video from $author.'),
      ),
    );
    _showBellNotificationSheet(author);
  }

  void _syncBellPreference(String author, String preference) {
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final hash = author.hashCode.abs().toRadixString(16).padLeft(32, '0');
      final formattedGuid = '${hash.substring(0,8)}-${hash.substring(8,12)}-${hash.substring(12,16)}-${hash.substring(16,20)}-${hash.substring(20,32)}';
      _apiClient.setBellPreference(
        channelId: formattedGuid,
        bellPreference: preference,
        token: appState.currentUser?.token,
      );
    } catch (_) {}
  }

  void _showBellNotificationSheet(String author) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_active, color: Colors.amber, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$author - Notifications',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active, color: Colors.amber),
                title: const Text('All (Every Video)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Automatically receive notifications whenever a new video is posted', style: TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: _channelBellSettings[author] == 'ALL' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  setState(() => _channelBellSettings[author] = 'ALL');
                  _syncBellPreference(author, 'ALL');
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(backgroundColor: const Color(0xFF10B981), content: Text('🔔 All video notifications enabled for $author!')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications_none, color: Colors.white70),
                title: const Text('Personalized', style: TextStyle(color: Colors.white)),
                subtitle: const Text('Occasional notifications based on your activity and trending videos', style: TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: _channelBellSettings[author] == 'PERSONALIZED' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  setState(() => _channelBellSettings[author] = 'PERSONALIZED');
                  _syncBellPreference(author, 'PERSONALIZED');
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Notifications set to Personalized for $author')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications_off_outlined, color: Colors.white54),
                title: const Text('None', style: TextStyle(color: Colors.white)),
                subtitle: const Text('Turn off all video notifications from this channel', style: TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: _channelBellSettings[author] == 'NONE' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  setState(() => _channelBellSettings[author] = 'NONE');
                  _syncBellPreference(author, 'NONE');
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('🔕 Notifications turned off for $author')),
                  );
                },
              ),
              const Divider(color: Colors.white10),
              ListTile(
                leading: const Icon(Icons.person_remove_outlined, color: Colors.redAccent),
                title: const Text('Unsubscribe from Channel', style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(ctx);
                  _toggleFollowChannel(author);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }


  final List<String> _subCategories = ['All', 'Trending', 'Drama', 'Series', 'Music', 'Gaming', 'News', 'Tech', 'Vlogs'];

  String _getCategoryLabel(String cat) {
    switch (cat) {
      case 'All': return '⚡ All';
      case 'Trending': return '🔥 Trending';
      case 'Drama': return '🎭 Drama';
      case 'Series': return '📺 Series';
      case 'Music': return '🎵 Music';
      case 'Gaming': return '🎮 Gaming';
      case 'News': return '📰 News';
      case 'Tech': return '💻 Tech';
      case 'Vlogs': return '📹 Vlogs';
      default: return cat;
    }
  }

  bool _matchesCategory(String itemCategory, String? seriesName, String itemTitle, String selectedCat) {
    if (selectedCat == 'All') return true;
    final catLower = itemCategory.toLowerCase();
    final selLower = selectedCat.toLowerCase();
    final titleLower = itemTitle.toLowerCase();
    final seriesLower = (seriesName ?? '').toLowerCase();

    if (selLower == 'trending') {
      return catLower == 'trending' || titleLower.contains('trend') || titleLower.contains('viral');
    }
    if (selLower == 'drama') {
      return catLower == 'drama' || catLower == 'series' || seriesLower.isNotEmpty || titleLower.contains('drama') || titleLower.contains('natok');
    }
    if (selLower == 'series') {
      return catLower == 'series' || catLower == 'drama' || seriesLower.isNotEmpty || titleLower.contains('series') || titleLower.contains('episode');
    }
    return catLower == selLower || titleLower.contains(selLower);
  }

  final List<Map<String, dynamic>> _quickVideos = [
    {
      'title': 'A day in my life #vlog #bikelife',
      'author': 'Tanzin Ahmed',
      'views': '12.5K',
      'duration': '00:28',
      'category': 'Vlogs',
      'avatar': 'https://i.pravatar.cc/150?img=1',
      'thumbnail': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=600&q=80',
    },
    {
      'title': 'Bike stunt practice #bikelife',
      'author': 'Rider Hridoy',
      'views': '22.1K',
      'duration': '00:45',
      'category': 'Gaming',
      'avatar': 'https://i.pravatar.cc/150?img=2',
      'thumbnail': 'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=600&q=80',
    },
    {
      'title': 'Beautiful moment in the nature 🌲',
      'author': 'Travel With Shuvo',
      'views': '18.7K',
      'duration': '00:31',
      'category': 'Vlogs',
      'avatar': 'https://i.pravatar.cc/150?img=3',
      'thumbnail': 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=600&q=80',
    },
    {
      'title': 'Dance Vibes - Feel the beat! 💃',
      'author': 'Nusrat Jahan',
      'views': '9.3K',
      'duration': '00:20',
      'category': 'Music',
      'avatar': 'https://i.pravatar.cc/150?img=4',
      'thumbnail': 'https://images.unsplash.com/photo-1547153760-18fc86324498?auto=format&fit=crop&w=600&q=80',
    },
    {
      'title': 'Duniya Takaar Golam - Dramatic Teaser 🔥 #drama',
      'author': 'Drama Hub',
      'views': '84.2K',
      'duration': '00:35',
      'category': 'Drama',
      'avatar': 'https://i.pravatar.cc/150?img=11',
      'thumbnail': 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=600&q=80',
    },
    {
      'title': 'Series Climax Scene - Watch till end! 📺 #series',
      'author': 'Bangla Natok Series',
      'views': '67.5K',
      'duration': '00:42',
      'category': 'Series',
      'avatar': 'https://i.pravatar.cc/150?img=8',
      'thumbnail': 'https://images.unsplash.com/photo-1485846234645-a62644f84728?auto=format&fit=crop&w=600&q=80',
    },
    {
      'title': 'Top 3 AI Tools You Must Use in 2026 💻 #tech',
      'author': 'Ahmad Tech TV',
      'views': '54.8K',
      'duration': '00:38',
      'category': 'Tech',
      'avatar': 'https://i.pravatar.cc/150?img=7',
      'thumbnail': 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=600&q=80',
    },
    {
      'title': 'Breaking News Flash: Live Update 📰 #news',
      'author': 'Independent Television',
      'views': '41.3K',
      'duration': '00:25',
      'category': 'News',
      'avatar': 'https://i.pravatar.cc/150?img=5',
      'thumbnail': 'https://images.unsplash.com/photo-1579546929518-9e396f3cc809?auto=format&fit=crop&w=600&q=80',
    },
    {
      'title': 'Insane 1v4 Clutch Win in Tournament 🎮 #gaming',
      'author': 'Pro Gamer BD',
      'views': '35.4K',
      'duration': '00:29',
      'category': 'Gaming',
      'avatar': 'https://i.pravatar.cc/150?img=9',
      'thumbnail': 'https://images.unsplash.com/photo-1542751371-adc38448a05e?auto=format&fit=crop&w=600&q=80',
    },
    {
      'title': 'Acoustic Guitar Riff Live Session 🎸 #music',
      'author': 'Acoustic Beats',
      'views': '29.7K',
      'duration': '00:33',
      'category': 'Music',
      'avatar': 'https://i.pravatar.cc/150?img=10',
      'thumbnail': 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&w=600&q=80',
    },
  ];

  final List<Map<String, dynamic>> _fullVideos = [
    {
      'title': 'Duniya Takaar Golam | Episode 1 - The Rise',
      'author': 'Drama Hub',
      'views': '1.2M views',
      'timeAgo': '3 days ago',
      'duration': '18:42',
      'category': 'Drama',
      'thumbnail': 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
      'seriesName': 'Duniya Takaar Golam',
      'episodeNumber': 1,
      'isVerified': true,
    },
    {
      'title': 'Family Crisis | Complete Mega Series Finale',
      'author': 'Bangla Natok Series',
      'views': '890K views',
      'timeAgo': '5 days ago',
      'duration': '38:15',
      'category': 'Series',
      'thumbnail': 'https://images.unsplash.com/photo-1485846234645-a62644f84728?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://i.pravatar.cc/150?img=8',
      'seriesName': 'Family Crisis',
      'episodeNumber': 12,
      'isVerified': true,
    },
    {
      'title': 'New Digital Banking Era Explained | ITV Special',
      'author': 'Independent Television',
      'views': '341K views',
      'timeAgo': '3 days ago',
      'duration': '14:20',
      'category': 'News',
      'thumbnail': 'https://images.unsplash.com/photo-1579546929518-9e396f3cc809?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
    },
    {
      'title': 'Viral Trend Analysis & Global Creator Economy',
      'author': 'World News Network',
      'views': '215K views',
      'timeAgo': '4 days ago',
      'duration': '14:10',
      'category': 'News',
      'thumbnail': 'https://images.unsplash.com/photo-1504711434969-e33886168f5c?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://i.pravatar.cc/150?img=12',
    },
    {
      'title': 'Exploring the Most Beautiful Places on Earth 🌍',
      'author': 'Travel With Shuvo',
      'views': '125K views',
      'timeAgo': '2 days ago',
      'duration': '24:35',
      'category': 'Vlogs',
      'thumbnail': 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://i.pravatar.cc/150?img=3',
    },
    {
      'title': 'Success Mindset: Habits of Highly Successful People',
      'author': 'Life Motivation',
      'views': '98K views',
      'timeAgo': '5 days ago',
      'duration': '32:10',
      'category': 'Trending',
      'thumbnail': 'https://images.unsplash.com/photo-1475721027785-f74eccf877e2?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://i.pravatar.cc/150?img=14',
    },
    {
      'title': 'iPhone 16 Pro Max Deep Review & Gemini AI Test',
      'author': 'Ahmad Tech TV',
      'views': '390K views',
      'timeAgo': '1 week ago',
      'duration': '18:42',
      'category': 'Tech',
      'thumbnail': 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://i.pravatar.cc/150?img=7',
      'isVerified': true,
    },
    {
      'title': 'Street Food Tour: Best Hidden Gems 🍱',
      'author': 'Food Explorer',
      'views': '65K views',
      'timeAgo': '1 week ago',
      'duration': '15:20',
      'category': 'Vlogs',
      'thumbnail': 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://i.pravatar.cc/150?img=15',
    },
    {
      'title': 'Shundor Shondha | Official Acoustic Music Video 🎵',
      'author': 'Acoustic Vibes BD',
      'views': '850K views',
      'timeAgo': '6 days ago',
      'duration': '04:45',
      'category': 'Music',
      'thumbnail': 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://i.pravatar.cc/150?img=10',
      'isVerified': true,
    },
    {
      'title': 'PUBG Mobile Global Championship - Grand Final Highlights 🎮',
      'author': 'Esports Arena',
      'views': '1.1M views',
      'timeAgo': '4 days ago',
      'duration': '22:15',
      'category': 'Gaming',
      'thumbnail': 'https://images.unsplash.com/photo-1542751371-adc38448a05e?auto=format&fit=crop&w=800&q=80',
      'avatar': 'https://i.pravatar.cc/150?img=9',
      'isVerified': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadDynamicVideos();
  }

  Future<void> _loadDynamicVideos() async {
    setState(() => _isLoading = true);
    final fetched = await _apiClient.fetchVideos();
    if (fetched.isNotEmpty && mounted) {
      setState(() {
        final existingTitles = _quickVideos.map((v) => v['title']?.toString()).toSet();
        for (var item in fetched) {
          if (!existingTitles.contains(item.title)) {
            _quickVideos.insert(0, {
              'title': item.title,
              'author': item.channelName ?? item.authorName,
              'views': '${item.viewsCount}',
              'duration': item.duration,
              'category': item.category.isNotEmpty ? item.category : 'Vlogs',
              'avatar': item.authorAvatar,
              'thumbnail': item.thumbnailUrl,
            });
          }
        }
      });
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _videoSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        titleSpacing: 8,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SkayHighAppLogo(size: 28, borderRadius: 7),
            SizedBox(width: 8),
            Text(
              'SkayHigh',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: -0.3),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Video Notifications',
            icon: Stack(
              children: [
                const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 24),
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                  ),
                ),
              ],
            ),
            onPressed: () => VideoNotificationsSheet.show(context),
          ),
          IconButton(
            tooltip: 'Upload / Post Video',
            icon: const Icon(Icons.video_call_rounded, color: Color(0xFF00C6FF), size: 26),
            onPressed: () => _showCreateVideoDialog(context),
          ),
          Consumer<AppState>(
            builder: (context, appState, _) {
              final user = appState.currentUser;
              return GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UserProfileScreen()),
                ),
                child: Container(
                  margin: const EdgeInsets.only(right: 12, left: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
                  ),
                  child: CircleAvatar(
                    radius: 14,
                    backgroundImage: NetworkImage('https://i.pravatar.cc/150?u=${user?.userId ?? "guest"}'),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              if (_isLoading) const LinearProgressIndicator(minHeight: 2, color: AppTheme.cosmicAccentPurple),

              // Dedicated Video Search Bar with Grid/Feed View Switcher (Req 1 & 8)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.cosmicCardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24, width: 1.1),
                        ),
                        child: TextField(
                          controller: _videoSearchController,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF38BDF8), size: 20),
                            hintText: 'Search videos, creators & channels...',
                            hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            suffixIcon: _videoSearchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, color: Colors.white54, size: 16),
                                    onPressed: () {
                                      _videoSearchController.clear();
                                      setState(() => _videoSearchQuery = '');
                                    },
                                  )
                                : null,
                          ),
                          onChanged: (val) => setState(() => _videoSearchQuery = val.trim().toLowerCase()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Grid / Feed View Switcher Button
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.cosmicCardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _isGridView ? const Color(0xFF38BDF8) : Colors.white12,
                          width: _isGridView ? 1.5 : 1,
                        ),
                      ),
                      child: IconButton(
                        tooltip: _isGridView ? 'Switch to Full Feed View' : 'Switch to 2-Column Grid View',
                        icon: Icon(
                          _isGridView ? Icons.view_agenda_rounded : Icons.grid_view_rounded,
                          color: _isGridView ? const Color(0xFF38BDF8) : Colors.white70,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _isGridView = !_isGridView),
                      ),
                    ),
                  ],
                ),
              ),

              // Crystal-Clear Filter Group Bar (Req 8: "ফিল্টার গ্রুপ আরো ক্লিয়ার হবে")
              Container(
                height: 50,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 14, right: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.6)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.filter_list_rounded, color: Color(0xFF38BDF8), size: 14),
                            SizedBox(width: 4),
                            Text(
                              'Filter Group',
                              style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(right: 14),
                        itemCount: _subCategories.length,
                        itemBuilder: (context, index) {
                          final isSelected = _subCategoryIndex == index;
                          final categoryName = _subCategories[index];
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _subCategoryIndex = index;
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  gradient: isSelected
                                      ? const LinearGradient(
                                          colors: [Color(0xFF7C3AED), Color(0xFF2563EB)],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        )
                                      : null,
                                  color: isSelected ? null : AppTheme.cosmicCardBg,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected ? const Color(0xFF38BDF8) : AppTheme.cosmicCardBorder,
                                    width: isSelected ? 1.6 : 1,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: const Color(0xFF7C3AED).withValues(alpha: 0.4),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isSelected) ...[
                                      const Icon(Icons.check_circle_rounded, color: Colors.white, size: 13),
                                      const SizedBox(width: 5),
                                    ],
                                    Text(
                                      _getCategoryLabel(categoryName),
                                      style: TextStyle(
                                        color: isSelected ? Colors.white : Colors.white70,
                                        fontSize: 12,
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Unified Stream Feed
              Expanded(
                child: _buildUnifiedVideoFeed(),
              ),
            ],
          ),
          const FloatingMiniPlayerOverlay(),
        ],
      ),
    );
  }

  // Unified Video Stream Feed matching YouTube / SkayHigh (Screen 1 & 2 design)
  Widget _buildUnifiedVideoFeed() {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        final query = _videoSearchQuery.trim().toLowerCase();
        final selectedCat = _subCategories[_subCategoryIndex];

        // Filter uploaded videos
        final uploaded = appState.uploadedVideos.where((v) {
          if (query.isNotEmpty) {
            final match = v.title.toLowerCase().contains(query) || v.authorName.toLowerCase().contains(query);
            if (!match) return false;
          }
          return _matchesCategory(v.category, null, v.title, selectedCat);
        }).toList();

        // Filter quick videos / shorts
        final filteredShorts = _quickVideos.where((video) {
          if (query.isNotEmpty) {
            final title = (video['title'] ?? '').toString().toLowerCase();
            final author = (video['author'] ?? '').toString().toLowerCase();
            if (!title.contains(query) && !author.contains(query)) return false;
          }
          final cat = (video['category'] ?? '').toString();
          final title = (video['title'] ?? '').toString();
          return _matchesCategory(cat, null, title, selectedCat);
        }).toList();

        // Filter full videos
        final filteredFullVideos = _fullVideos.where((video) {
          if (query.isNotEmpty) {
            final title = (video['title'] ?? '').toString().toLowerCase();
            final author = (video['author'] ?? '').toString().toLowerCase();
            if (!title.contains(query) && !author.contains(query)) return false;
          }
          final cat = (video['category'] ?? '').toString();
          final series = video['seriesName']?.toString();
          final title = (video['title'] ?? '').toString();
          return _matchesCategory(cat, series, title, selectedCat);
        }).toList();

        if (uploaded.isEmpty && filteredShorts.isEmpty && filteredFullVideos.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.videocam_off_outlined, color: Colors.white38, size: 48),
                const SizedBox(height: 12),
                Text(
                  query.isNotEmpty
                      ? 'No videos found matching "$query"'
                      : 'No videos found in "$selectedCat"',
                  style: const TextStyle(color: Colors.white60, fontSize: 14),
                ),
              ],
            ),
          );
        }

        // If Grid View is active: render 2-column video grid matching user screenshot
        if (_isGridView) {
          final List<Map<String, dynamic>> combinedGridItems = [];
          for (var u in uploaded) {
            combinedGridItems.add({
              'title': u.title,
              'author': u.authorName,
              'views': '${u.viewsCount} views',
              'duration': u.duration,
              'avatar': u.authorAvatar,
              'thumbnail': u.thumbnailUrl,
              'isVerified': true,
            });
          }
          combinedGridItems.addAll(filteredShorts);
          combinedGridItems.addAll(filteredFullVideos);
          return _buildVideoGrid(combinedGridItems);
        }

        // Else Feed View: render YouTube 16:9 cards
        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            // User Uploaded Videos (if any)
            if (uploaded.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: const [
                    Icon(Icons.video_library_rounded, color: Color(0xFF00C6FF), size: 16),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Your Video Uploads',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Color(0xFF00C6FF), fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              ...uploaded.map((vid) => _buildYoutubeStyleVideoCard(
                    title: vid.title,
                    author: vid.authorName,
                    avatar: vid.authorAvatar,
                    views: '${vid.viewsCount} views',
                    timeAgo: 'Just now',
                    duration: vid.duration,
                    thumbnail: vid.thumbnailUrl,
                    isVerified: true,
                    onTap: () {
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => FullVideoPlayerScreen(video: vid)));
                    },
                  )),
              const Divider(color: Colors.white12, height: 20),
            ],

            // Trending Shorts Horizontal Tray
            if (filteredShorts.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: const [
                    Icon(Icons.bolt_rounded, color: Color(0xFFEF4444), size: 18),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Trending Shorts & Quick Clips',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 220,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: filteredShorts.length,
                  itemBuilder: (context, index) {
                    final video = filteredShorts[index];
                    return GestureDetector(
                      onTap: () => _openVideoPlayer(context, video),
                      child: Container(
                        width: 140,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          image: DecorationImage(
                            image: NetworkImage(video['thumbnail']),
                            fit: BoxFit.cover,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(
                                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.85)],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  video['duration'],
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 8,
                              left: 8,
                              right: 8,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    video['title'],
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      CircleAvatar(radius: 7, backgroundImage: NetworkImage(video['avatar'])),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          video['author'],
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Colors.white70, fontSize: 9.5),
                                        ),
                                      ),
                                    ],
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
              const SizedBox(height: 16),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 12),
            ],

            // Main Video Cards (YouTube 16:9 Style)
            ...filteredFullVideos.map((video) {
              return _buildYoutubeStyleVideoCard(
                title: video['title']?.toString() ?? '',
                author: video['author']?.toString() ?? '',
                avatar: video['avatar']?.toString() ?? 'https://i.pravatar.cc/150',
                views: video['views']?.toString() ?? '',
                timeAgo: video['timeAgo']?.toString() ?? 'Recently',
                duration: video['duration']?.toString() ?? '15:00',
                thumbnail: video['thumbnail']?.toString() ?? '',
                isVerified: video['isVerified'] == true,
                onTap: () => _openVideoPlayer(context, video),
              );
            }),
          ],
        );
      },
    );
  }

  // 2-Column Video Grid (Matching user screenshot: duration on top-left, PiP icon on top-right, title, avatar, author, views at bottom)
  Widget _buildVideoGrid(List<Map<String, dynamic>> items) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.70,
        crossAxisSpacing: 10,
        mainAxisSpacing: 12,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final video = items[index];
        final author = (video['author'] ?? 'Creator').toString();
        final isSubbed = _followedChannels.contains(author);
        return GestureDetector(
          onTap: () => _openVideoPlayer(context, video),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
              image: DecorationImage(
                image: NetworkImage(video['thumbnail'] ?? ''),
                fit: BoxFit.cover,
                onError: (_, __) {},
              ),
            ),
            child: Stack(
              children: [
                // Dark Gradient overlay
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.15),
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.9),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                // Duration Badge (Top Left - matching screenshot e.g. 00:28)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white24, width: 0.5),
                    ),
                    child: Text(
                      video['duration'] ?? '00:30',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                // Pop-up / PiP Mini Player Icon (Top Right - matching screenshot)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.5), width: 0.8),
                    ),
                    child: const Icon(
                      Icons.picture_in_picture_alt_rounded,
                      color: Color(0xFF38BDF8),
                      size: 14,
                    ),
                  ),
                ),
                // Bottom Metadata (Title, Avatar, Author, Views)
                Positioned(
                  bottom: 8,
                  left: 8,
                  right: 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        video['title'] ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          height: 1.25,
                          shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 9,
                            backgroundImage: NetworkImage(video['avatar'] ?? 'https://i.pravatar.cc/150'),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              author,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.visibility_rounded, color: Colors.white60, size: 11),
                          const SizedBox(width: 2),
                          Text(
                            (video['views'] ?? '12.5K').toString().replaceAll(' views', ''),
                            style: const TextStyle(color: Colors.white60, fontSize: 9.5, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      // Subscribe -> Bell Icon Bar on Grid Card (Req 1)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (!isSubbed)
                            GestureDetector(
                              onTap: () => _toggleFollowChannel(author),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.subscriptions_rounded, color: Colors.white, size: 10),
                                    SizedBox(width: 3),
                                    Text(
                                      'Subscribe',
                                      style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else ...[
                            GestureDetector(
                              onTap: () => _toggleFollowChannel(author),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white24, width: 0.6),
                                ),
                                child: const Text(
                                  'Subscribed',
                                  style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            GestureDetector(
                              onTap: () => _onTapBellIcon(author),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: _channelBellSettings[author] == 'ALL'
                                      ? Colors.amber.withValues(alpha: 0.25)
                                      : Colors.black.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _channelBellSettings[author] == 'ALL' ? Colors.amber : Colors.white54,
                                    width: 1,
                                  ),
                                ),
                                child: Icon(
                                  _channelBellSettings[author] == 'NONE'
                                      ? Icons.notifications_off_outlined
                                      : (_channelBellSettings[author] == 'ALL'
                                          ? Icons.notifications_active
                                          : Icons.notifications_none_rounded),
                                  color: _channelBellSettings[author] == 'ALL' ? Colors.amber : Colors.white,
                                  size: 13,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildYoutubeStyleVideoCard({
    required String title,
    required String author,
    required String avatar,
    required String views,
    required String timeAgo,
    required String duration,
    required String thumbnail,
    bool isVerified = false,
    required VoidCallback onTap,
  }) {
    final isLive = duration.toUpperCase() == 'LIVE';
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 16:9 Thumbnail Container
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                children: [
                  Image.network(
                    thumbnail,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1E293B)),
                  ),
                  // Automatic TV Watermark Bug (Corner branding badge with avatar & name)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white24, width: 0.8),
                        boxShadow: const [
                          BoxShadow(color: Colors.black45, blurRadius: 4),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.only(right: 4.5),
                            decoration: const BoxDecoration(
                              color: Color(0xFFEF4444),
                              shape: BoxShape.circle,
                            ),
                          ),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              avatar,
                              width: 15,
                              height: 15,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.tv_rounded, color: Colors.white, size: 12),
                            ),
                          ),
                          const SizedBox(width: 4.5),
                          Text(
                            author,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.2,
                              shadows: [Shadow(color: Colors.black, blurRadius: 2)],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: isLive ? 8 : 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: isLive ? const Color(0xFFEF4444) : Colors.black87,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        duration,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Video Details Row below thumbnail
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundImage: NetworkImage(avatar),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              author,
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            if (isVerified)
                              const Icon(Icons.verified, color: Color(0xFF00C6FF), size: 13),

                            // YouTube-style Subscribe Button & Dynamic Bell Icon (Req 1)
                            if (!_followedChannels.contains(author))
                              GestureDetector(
                                onTap: () => _toggleFollowChannel(author),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF4444),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Text('Subscribe', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
                                ),
                              )
                            else ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: Colors.white12,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text('Subscribed', style: TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.bold)),
                              ),
                              // YouTube-Style Notification Bell Icon (🔔)
                              GestureDetector(
                                onTap: () => _onTapBellIcon(author),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white10,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white24, width: 0.8),
                                  ),
                                  child: Icon(
                                    _channelBellSettings[author] == 'NONE'
                                        ? Icons.notifications_off_outlined
                                        : (_channelBellSettings[author] == 'ALL'
                                            ? Icons.notifications_active
                                            : Icons.notifications_none_rounded),
                                    color: _channelBellSettings[author] == 'ALL' ? Colors.amber : Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ],

                            const Text('•', style: TextStyle(color: Colors.white38, fontSize: 12)),
                            Text(
                              views,
                              style: const TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                            const Text('•', style: TextStyle(color: Colors.white38, fontSize: 12)),
                            Text(
                              timeAgo,
                              style: const TextStyle(color: Colors.white38, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_vert, color: Colors.white60, size: 20),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateVideoDialog(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 1)),
    );
  }

  void _openVideoPlayer(BuildContext context, Map<String, dynamic> video) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(video: video),
      ),
    );
  }
}


// Video Player & Details Screen
class VideoPlayerScreen extends StatefulWidget {
  final Map<String, dynamic> video;

  const VideoPlayerScreen({super.key, required this.video});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  bool _isSubscribed = false;
  String _bellMode = 'ALL';
  bool _isLiked = false;
  bool _isSaved = false;
  bool _isDownloaded = false;

  void _showBellOptions(BuildContext context, String author) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_active, color: Colors.amber, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$author - Notifications',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active, color: Colors.amber),
                title: const Text('All (Every Video)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Automatically receive notifications whenever a new video is posted', style: TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: _bellMode == 'ALL' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  setState(() => _bellMode = 'ALL');
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(backgroundColor: const Color(0xFF10B981), content: Text('🔔 All video notifications enabled for $author!')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications_none, color: Colors.white70),
                title: const Text('Personalized', style: TextStyle(color: Colors.white)),
                subtitle: const Text('Occasional notifications based on recommendations', style: TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: _bellMode == 'PERSONALIZED' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  setState(() => _bellMode = 'PERSONALIZED');
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Notifications set to Personalized for $author')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications_off_outlined, color: Colors.white54),
                title: const Text('None', style: TextStyle(color: Colors.white)),
                subtitle: const Text('Turn off all video notifications from this channel', style: TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: _bellMode == 'NONE' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  setState(() => _bellMode = 'NONE');
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('🔕 Notifications turned off for $author')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final authorName = (video['author'] ?? 'Creator Name').toString();

    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Video Player Mockup Box
            Container(
              height: 220,
              width: double.infinity,
              color: Colors.black,
              child: Stack(
                children: [
                  Image.network(
                    video['thumbnail'] ?? '',
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1E293B)),
                  ),
                  Container(color: Colors.black38),
                  const Center(
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.black54,
                      child: Icon(Icons.play_arrow, color: Colors.white, size: 36),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: InkWell(
                      onTap: () {
                        final vModel = FullVideoModel(
                          id: video['id']?.toString() ?? 'vid-${video['title'].hashCode.abs()}',
                          authorId: video['authorId']?.toString() ?? 'creator-1',
                          authorName: video['author']?.toString() ?? 'Creator',
                          authorAvatar: video['avatar']?.toString() ?? 'https://i.pravatar.cc/150?img=3',
                          channelName: video['author']?.toString(),
                          title: video['title']?.toString() ?? 'Video Stream',
                          category: 'Entertainment',
                          videoUrl: video['videoUrl']?.toString() ?? 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
                          thumbnailUrl: video['thumbnail'] ?? '',
                          duration: video['duration'] ?? '10:00',
                          viewsCount: 1500,
                          likesCount: 320,
                          commentsCount: 42,
                          sharesCount: 18,
                          createdAt: DateTime.now(),
                        );
                        FloatingVideoManager.instance.playVideo(vModel, isMinimized: true);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Color(0xFF2563EB),
                            duration: Duration(seconds: 2),
                            content: Text('Floating Video Player Activated'),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.6), width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF38BDF8).withValues(alpha: 0.25),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.picture_in_picture_alt_rounded, color: Color(0xFF38BDF8), size: 16),
                            SizedBox(width: 5),
                            Text(
                              'Pop-up',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    bottom: 10,
                    left: 16,
                    right: 16,
                    child: Row(
                      children: [
                        Text('05:30', style: TextStyle(color: Colors.white, fontSize: 11)),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: LinearProgressIndicator(
                              value: 0.25,
                              color: AppTheme.cosmicAccentPurple,
                              backgroundColor: Colors.white24,
                            ),
                          ),
                        ),
                        Text('24:35', style: TextStyle(color: Colors.white, fontSize: 11)),
                        SizedBox(width: 8),
                        Icon(Icons.fullscreen, color: Colors.white, size: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Video Meta & Actions
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video['title'] ?? 'Video Title',
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${video['views'] ?? '125K views'} • 2 days ago • #travel #nature',
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    const SizedBox(height: 16),

                    // Author Channel Row with Subscribe & Bell
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundImage: NetworkImage(video['avatar'] ?? 'https://i.pravatar.cc/150?img=3'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                authorName,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const Text(
                                '125K Subscribers',
                                style: TextStyle(color: Colors.white38, fontSize: 11),
                              ),
                            ],
                          ),
                        ),

                        // Interactive YouTube-style Subscribe Button & Bell Icon
                        if (!_isSubscribed)
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _isSubscribed = true;
                                _bellMode = 'PERSONALIZED';
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: const Color(0xFF2563EB),
                                  content: Text('Subscribed to $authorName! Tap the Bell icon (🔔) to receive automatic notifications for every new video.'),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            ),
                            child: const Text('Subscribe', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          )
                        else ...[
                          OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _isSubscribed = false;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Unsubscribed from $authorName')),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white24),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            ),
                            child: const Text('Subscribed', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () {
                              setState(() => _bellMode = 'ALL');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: const Color(0xFF10B981),
                                  content: Text('🔔 Automatic notifications enabled! You will receive notifications for every new video from $authorName.'),
                                ),
                              );
                              _showBellOptions(context, authorName);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: _bellMode == 'ALL' ? Colors.amber.withValues(alpha: 0.2) : Colors.white12,
                                shape: BoxShape.circle,
                                border: Border.all(color: _bellMode == 'ALL' ? Colors.amber : Colors.white24, width: 0.9),
                              ),
                              child: Icon(
                                _bellMode == 'NONE'
                                    ? Icons.notifications_off_outlined
                                    : (_bellMode == 'ALL' ? Icons.notifications_active : Icons.notifications_none_rounded),
                                color: _bellMode == 'ALL' ? Colors.amber : Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Action Buttons (Like, Pop-up, Share, Download, Save)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildActionButton(
                          Icons.picture_in_picture_alt_rounded,
                          'Pop-up',
                          isHighlighted: true,
                          onTap: () {
                            final vModel = FullVideoModel(
                              id: video['id']?.toString() ?? 'vid-${video['title'].hashCode.abs()}',
                              authorId: video['authorId']?.toString() ?? 'creator-1',
                              authorName: video['author']?.toString() ?? 'Creator',
                              authorAvatar: video['avatar']?.toString() ?? 'https://i.pravatar.cc/150?img=3',
                              channelName: video['author']?.toString(),
                              title: video['title']?.toString() ?? 'Video Stream',
                              category: 'Entertainment',
                              videoUrl: video['videoUrl']?.toString() ?? 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
                              thumbnailUrl: video['thumbnail'] ?? '',
                              duration: video['duration'] ?? '10:00',
                              viewsCount: 1500,
                              likesCount: 320,
                              commentsCount: 42,
                              sharesCount: 18,
                              createdAt: DateTime.now(),
                            );
                            FloatingVideoManager.instance.playVideo(vModel, isMinimized: true);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: Color(0xFF2563EB),
                                duration: Duration(seconds: 2),
                                content: Text('Floating Video Player Activated'),
                              ),
                            );
                          },
                        ),
                        _buildActionButton(
                          _isLiked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                          _isLiked ? 'Liked' : 'Like',
                          isHighlighted: _isLiked,
                          onTap: () async {
                            final becomingLiked = !_isLiked;
                            setState(() => _isLiked = becomingLiked);
                            final videoId = video['id']?.toString();
                            bool ok = false;
                            if (videoId != null && becomingLiked) {
                              final appState = Provider.of<AppState>(context, listen: false);
                              ok = await appState.likeVideo(videoId);
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    becomingLiked
                                        ? (ok ? 'Liked video!' : 'Liked video!')
                                        : 'Removed like',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        _buildActionButton(
                          Icons.share_outlined,
                          'Share',
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Shared "${video['title'] ?? 'Video'}" to your feed!'),
                              ),
                            );
                          },
                        ),
                        _buildActionButton(
                          _isDownloaded ? Icons.download_done_rounded : Icons.download_outlined,
                          _isDownloaded ? 'Offline' : 'Download',
                          isHighlighted: _isDownloaded,
                          onTap: () {
                            final becomingOffline = !_isDownloaded;
                            setState(() => _isDownloaded = becomingOffline);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  becomingOffline
                                      ? 'Saved "${video['title'] ?? 'Video'}" for offline viewing!'
                                      : 'Removed from offline downloads',
                                ),
                              ),
                            );
                          },
                        ),
                        _buildActionButton(
                          _isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline,
                          _isSaved ? 'Saved' : 'Save',
                          isHighlighted: _isSaved,
                          onTap: () async {
                            final becomingSaved = !_isSaved;
                            setState(() => _isSaved = becomingSaved);
                            final videoId = video['id']?.toString();
                            if (videoId != null) {
                              final appState = Provider.of<AppState>(context, listen: false);
                              final token = appState.currentUser?.token;
                              if (token != null && !token.startsWith('demo-')) {
                                await appState.api.toggleSaveContent(token, 'FullVideo', videoId);
                              }
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    becomingSaved ? 'Video saved to your collection!' : 'Removed from saved videos',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white12, height: 32),

                    // Description Box
                    const Text('About this video', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    const Text(
                      'Join me as I explore the most beautiful places on earth. Nature, adventure, and peace — all in one journey.',
                      style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, {VoidCallback? onTap, bool isHighlighted = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: isHighlighted ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6) : null,
        decoration: isHighlighted
            ? BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isHighlighted ? Colors.white : Colors.white70, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isHighlighted ? Colors.white : Colors.white60,
                fontSize: 10,
                fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


