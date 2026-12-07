import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../services/floating_video_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_mini_player_overlay.dart';
import '../widgets/real_video_player_surface.dart';
import 'create_unified_post_screen.dart';
import 'video_notifications_sheet.dart';
import 'video_search_series_screen.dart';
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

  final Set<String> _followedChannels = {};
  final Map<String, String> _channelBellSettings = {};
  final Map<String, String> _authorToChannelId = {};
  String _videoSearchQuery = '';
  final TextEditingController _videoSearchController = TextEditingController();

  void _toggleFollowChannel(String author, {String? channelId}) {
    final resolvedChannelId = channelId ?? _authorToChannelId[author];
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    final becomingSubscribed = !_followedChannels.contains(author);
    setState(() {
      if (!becomingSubscribed) {
        _followedChannels.remove(author);
        _channelBellSettings.remove(author);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Stopped supporting $author')),
        );
      } else {
        _followedChannels.add(author);
        _channelBellSettings[author] = 'PERSONALIZED';
        _syncBellPreference(author, 'PERSONALIZED', channelId: resolvedChannelId);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF2563EB),
            content: Text('Supporting $author! Tap the Bell icon to receive notifications for every new video.'),
          ),
        );
      }
    });
    if (token != null && token.isNotEmpty && !token.startsWith('demo-') && resolvedChannelId != null && resolvedChannelId.isNotEmpty) {
      _apiClient.toggleSubscribe(token, resolvedChannelId);
    }
  }

  void _onTapBellIcon(String author, {String? channelId}) {
    setState(() {
      _followedChannels.add(author);
      _channelBellSettings[author] = 'ALL';
    });
    _syncBellPreference(author, 'ALL', channelId: channelId ?? _authorToChannelId[author]);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF10B981),
        content: Text('Automatic notifications enabled for $author.'),
      ),
    );
    _showBellNotificationSheet(author);
  }

  void _syncBellPreference(String author, String preference, {String? channelId}) {
    final resolvedId = (channelId != null && channelId.isNotEmpty)
        ? channelId
        : _authorToChannelId[author];
    if (resolvedId == null || resolvedId.isEmpty) return;

    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) return;

    _apiClient.setBellPreference(
      channelId: resolvedId,
      bellPreference: preference,
      token: token,
    );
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
                title: const Text('Stop Supporting Channel', style: TextStyle(color: Colors.redAccent)),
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

  final List<Map<String, dynamic>> _quickVideos = [];

  final List<Map<String, dynamic>> _fullVideos = [];

  @override
  void initState() {
    super.initState();
    _loadDynamicVideos();
  }

  Future<void> _loadDynamicVideos() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      _apiClient.fetchVideos(),
      _apiClient.fetchShorts(),
    ]);
    final fetchedFull = results[0] as List<FullVideoModel>;
    final fetchedShorts = results[1] as List<QuickVideoModel>;
    if (mounted) {
      setState(() {
        _quickVideos.clear();
        _fullVideos.clear();
        for (final item in fetchedFull) {
          final authorLabel = item.channelName ?? item.authorName;
          final realChannelId = (item.channelId != null && item.channelId!.isNotEmpty)
              ? item.channelId!
              : item.authorId;
          if (realChannelId.isNotEmpty) {
            _authorToChannelId[authorLabel] = realChannelId;
          }
          if (item.isSubscribed) {
            _followedChannels.add(authorLabel);
          }
          _fullVideos.add({
            'id': item.id,
            'authorId': item.authorId,
            'channelId': realChannelId,
            'title': item.title,
            'description': item.description ?? '',
            'author': authorLabel,
            'views': '${item.viewsCount} views',
            'viewsCount': item.viewsCount,
            'likesCount': item.likesCount,
            'commentsCount': item.commentsCount,
            'sharesCount': item.sharesCount,
            'isLiked': item.isLiked,
            'isSaved': item.isSaved,
            'isSubscribed': item.isSubscribed,
            'timeAgo': 'Recently',
            'duration': item.duration,
            'category': item.category.isNotEmpty ? item.category : 'General',
            'avatar': item.authorAvatar,
            'thumbnail': item.thumbnailUrl,
            'videoUrl': item.videoUrl,
          });
        }
        for (final s in fetchedShorts) {
          final authorLabel = s.channelName ?? s.authorName;
          final realChannelId = (s.channelId != null && s.channelId!.isNotEmpty)
              ? s.channelId!
              : s.authorId;
          if (realChannelId.isNotEmpty) {
            _authorToChannelId[authorLabel] = realChannelId;
          }
          _quickVideos.add({
            'id': s.id,
            'authorId': s.authorId,
            'channelId': realChannelId,
            'title': s.title,
            'description': s.description ?? '',
            'author': authorLabel,
            'views': '${s.viewsCount} views',
            'viewsCount': s.viewsCount,
            'likesCount': s.likesCount,
            'commentsCount': s.commentsCount,
            'sharesCount': s.sharesCount,
            'isLiked': s.isLiked,
            'isSaved': s.isSaved,
            'isSubscribed': s.isFollowing,
            'isVerified': s.isVerified,
            'timeAgo': 'Recently',
            'duration': s.duration,
            'category': s.category.isNotEmpty ? s.category : 'Shorts',
            'avatar': s.authorAvatar,
            'thumbnail': s.thumbnailUrl,
            'videoUrl': s.videoUrl,
          });
        }
        _isLoading = false;
      });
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
        backgroundColor: AppTheme.cosmicBackground,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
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
            tooltip: 'Search Series & Playlists',
            icon: const Icon(Icons.playlist_play_rounded, color: Colors.white, size: 25),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VideoSearchSeriesScreen()),
            ),
          ),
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
                  child: Builder(
                    builder: (_) {
                      final avatar = user?.avatarUrl ?? '';
                      final hasAvatar = avatar.isNotEmpty && !avatar.contains('pravatar.cc');
                      final name = user?.displayName ?? 'U';
                      final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'U';
                      return CircleAvatar(
                        radius: 14,
                        backgroundColor: const Color(0xFF2563EB),
                        backgroundImage: hasAvatar ? NetworkImage(avatar) : null,
                        child: !hasAvatar
                            ? Text(initial, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))
                            : null,
                      );
                    },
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
          final seenIds = <String>{};
          for (var u in uploaded) {
            if (seenIds.add(u.id)) {
              combinedGridItems.add({
                'id': u.id,
                'authorId': u.authorId,
                'channelId': u.channelId ?? u.authorId,
                'title': u.title,
                'description': u.description ?? '',
                'author': u.authorName,
                'views': '${u.viewsCount} views',
                'viewsCount': u.viewsCount,
                'likesCount': u.likesCount,
                'commentsCount': u.commentsCount,
                'sharesCount': u.sharesCount,
                'duration': u.duration,
                'avatar': u.authorAvatar,
                'thumbnail': u.thumbnailUrl,
                'videoUrl': u.videoUrl,
                'isVerified': false,
              });
            }
          }
          for (final item in [...filteredShorts, ...filteredFullVideos]) {
            final vid = item['id']?.toString() ?? '';
            if (vid.isEmpty || seenIds.add(vid)) {
              combinedGridItems.add(item);
            }
          }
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
                    videoUrl: vid.videoUrl,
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
                          color: const Color(0xFF1E293B),
                          image: (video['thumbnail']?.toString().trim().isNotEmpty == true)
                              ? DecorationImage(
                                  image: NetworkImage(video['thumbnail'].toString()),
                                  fit: BoxFit.cover,
                                )
                              : null,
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
                                      Builder(builder: (_) {
                                        final av = (video['avatar']?.toString() ?? '').trim();
                                        final ok = av.isNotEmpty && !av.contains('pravatar.cc');
                                        return CircleAvatar(
                                          radius: 7,
                                          backgroundColor: const Color(0xFF334155),
                                          backgroundImage: ok ? NetworkImage(av) : null,
                                          child: ok ? null : const Icon(Icons.person, size: 8, color: Colors.white70),
                                        );
                                      }),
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
                avatar: video['avatar']?.toString() ?? '',
                views: video['views']?.toString() ?? '',
                timeAgo: video['timeAgo']?.toString() ?? 'Recently',
                duration: video['duration']?.toString() ?? '00:00',
                thumbnail: video['thumbnail']?.toString() ?? '',
                videoUrl: video['videoUrl']?.toString() ?? '',
                isVerified: video['isVerified'] == true,
                onTap: () => _openVideoPlayer(context, video),
              );
            }),
          ],
        );
      },
    );
  }

  // Responsive Video Grid (2 cols mobile, 3 cols tablet, 4 cols desktop)
  Widget _buildVideoGrid(List<Map<String, dynamic>> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 1050 ? 4 : (width >= 680 ? 3 : 2);
        return GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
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
                          Builder(
                            builder: (_) {
                              final av = (video['avatar']?.toString() ?? '').trim();
                              final hasAv = av.isNotEmpty && !av.contains('pravatar.cc');
                              final letter = author.trim().isNotEmpty ? author.trim()[0].toUpperCase() : 'C';
                              return CircleAvatar(
                                radius: 9,
                                backgroundColor: const Color(0xFF2563EB),
                                backgroundImage: hasAv ? NetworkImage(av) : null,
                                child: !hasAv
                                    ? Text(letter, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold))
                                    : null,
                              );
                            },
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
                                    Icon(Icons.volunteer_activism_rounded, color: Colors.white, size: 10),
                                    SizedBox(width: 3),
                                    Text(
                                      'Support',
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
                                  'Supporting',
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
    String videoUrl = '',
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
                  if (thumbnail.trim().isNotEmpty)
                    Image.network(
                      thumbnail,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1E293B)),
                    )
                  else
                    Container(
                      color: const Color(0xFF1E293B),
                      child: const Center(
                        child: Icon(Icons.play_circle_outline_rounded, color: Colors.white38, size: 48),
                      ),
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
                            child: avatar.trim().isNotEmpty
                                ? Image.network(
                                    avatar,
                                    width: 15,
                                    height: 15,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.tv_rounded, color: Colors.white, size: 12),
                                  )
                                : const Icon(Icons.tv_rounded, color: Colors.white, size: 12),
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
                    backgroundColor: const Color(0xFF1E293B),
                    backgroundImage: avatar.trim().isNotEmpty ? NetworkImage(avatar) : null,
                    child: avatar.trim().isEmpty
                        ? const Icon(Icons.person_rounded, color: Colors.white70, size: 18)
                        : null,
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
                                  child: const Text('Support', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
                                ),
                              )
                            else ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: Colors.white12,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text('Supporting', style: TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.bold)),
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
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: AppTheme.cosmicCardBg,
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
                        builder: (ctx) => SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading: const Icon(Icons.play_circle_outline, color: Colors.white70),
                                title: const Text('Play Video', style: TextStyle(color: Colors.white)),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  onTap();
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.share_outlined, color: Colors.white70),
                                title: const Text('Copy Video Link', style: TextStyle(color: Colors.white)),
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: videoUrl.isNotEmpty ? videoUrl : title));
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied to clipboard')));
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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
  bool _isPlaying = true;
  double _playbackProgress = 0.0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration? _seekTarget;

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void initState() {
    super.initState();
    _isSubscribed = widget.video['isSubscribed'] == true;
    _isLiked = widget.video['isLiked'] == true;
    _isSaved = widget.video['isSaved'] == true;
  }

  String? _resolveChannelId() {
    final ch = widget.video['channelId']?.toString().trim();
    if (ch != null && ch.isNotEmpty) return ch;
    final auth = widget.video['authorId']?.toString().trim();
    if (auth != null && auth.isNotEmpty) return auth;
    return null;
  }

  Future<void> _syncBellMode(String mode) async {
    final channelId = _resolveChannelId();
    if (channelId == null) return;
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) return;
    await Provider.of<AppState>(context, listen: false).api.setBellPreference(
      channelId: channelId,
      bellPreference: mode,
      token: token,
    );
  }

  FullVideoModel _toFullVideoModel() {
    final video = widget.video;
    return FullVideoModel(
      id: video['id']?.toString() ?? 'vid-${video['title'].hashCode.abs()}',
      authorId: video['authorId']?.toString() ?? 'creator-1',
      channelId: video['channelId']?.toString(),
      authorName: video['author']?.toString() ?? 'Creator',
      authorAvatar: (video['avatar']?.toString() ?? '').contains('pravatar.cc') ? '' : (video['avatar']?.toString() ?? ''),
      channelName: video['author']?.toString(),
      title: video['title']?.toString() ?? 'Video Stream',
      description: video['description']?.toString(),
      category: video['category']?.toString() ?? 'General',
      videoUrl: video['videoUrl']?.toString() ?? '',
      thumbnailUrl: video['thumbnail']?.toString() ?? '',
      duration: video['duration']?.toString() ?? '00:00',
      viewsCount: int.tryParse(video['viewsCount']?.toString() ?? '') ?? 0,
      likesCount: int.tryParse(video['likesCount']?.toString() ?? '') ?? 0,
      commentsCount: int.tryParse(video['commentsCount']?.toString() ?? '') ?? 0,
      sharesCount: int.tryParse(video['sharesCount']?.toString() ?? '') ?? 0,
      isLiked: _isLiked,
      isSaved: _isSaved,
      isSubscribed: _isSubscribed,
      createdAt: DateTime.now(),
    );
  }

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
                  _syncBellMode('ALL');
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
                  _syncBellMode('PERSONALIZED');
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
                  _syncBellMode('NONE');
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
            // Interactive Video Surface Header
            Container(
              height: 220,
              width: double.infinity,
              color: Colors.black,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RealVideoPlayerSurface(
                      videoUrl: (video['videoUrl'] ?? '').toString(),
                      thumbnailUrl: (video['thumbnail'] ?? '').toString(),
                      isPlaying: _isPlaying,
                      seekTarget: _seekTarget,
                      onProgress: (pos, dur, initialized) {
                        if (!mounted || !initialized) return;
                        setState(() {
                          _position = pos;
                          _duration = dur;
                          _playbackProgress = dur.inMilliseconds > 0
                              ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
                              : 0.0;
                        });
                      },
                    ),
                  ),
                  Container(color: Colors.black26),
                  Center(
                    child: Semantics(
                      button: true,
                      label: _isPlaying ? 'Pause video' : 'Play video',
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _isPlaying = !_isPlaying;
                          });
                        },
                        borderRadius: BorderRadius.circular(32),
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.black54,
                          child: Icon(
                            _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: IconButton(
                      tooltip: 'Back',
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: InkWell(
                      onTap: () {
                        FloatingVideoManager.instance.playVideo(_toFullVideoModel(), isMinimized: true);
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
                  Positioned(
                    bottom: 8,
                    left: 16,
                    right: 12,
                    child: Row(
                      children: [
                        Text(_formatDuration(_position), style: const TextStyle(color: Colors.white, fontSize: 11)),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                              trackHeight: 2.5,
                            ),
                            child: Slider(
                              value: _playbackProgress.clamp(0.0, 1.0),
                              activeColor: AppTheme.cosmicAccentPurple,
                              inactiveColor: Colors.white24,
                              onChanged: (v) {
                                setState(() {
                                  _playbackProgress = v;
                                  if (_duration.inMilliseconds > 0) {
                                    _seekTarget = Duration(milliseconds: (_duration.inMilliseconds * v).round());
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                        Text(
                          _duration.inSeconds > 0
                              ? _formatDuration(_duration)
                              : ((video['duration']?.toString().isNotEmpty == true) ? video['duration'].toString() : '00:00'),
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Open Full Video Player',
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                          icon: const Icon(Icons.fullscreen, color: Colors.white, size: 22),
                          onPressed: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => FullVideoPlayerScreen(
                                  video: _toFullVideoModel(),
                                  initialPosition: _position,
                                ),
                              ),
                            );
                          },
                        ),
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
                      '${video['views'] ?? '0 views'} • ${video['timeAgo'] ?? 'Recently'}',
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    const SizedBox(height: 16),

                    // Author Channel Row with Subscribe & Bell
                    Row(
                      children: [
                        Builder(
                          builder: (_) {
                            final av = (video['avatar']?.toString() ?? '').trim();
                            final hasAv = av.isNotEmpty && !av.contains('pravatar.cc');
                            final letter = authorName.trim().isNotEmpty ? authorName.trim()[0].toUpperCase() : 'C';
                            return CircleAvatar(
                              radius: 20,
                              backgroundColor: const Color(0xFF2563EB),
                              backgroundImage: hasAv ? NetworkImage(av) : null,
                              child: !hasAv
                                  ? Text(letter, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))
                                  : null,
                            );
                          },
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
                              Text(
                                _isSubscribed ? 'Supporting' : 'Creator Channel',
                                style: const TextStyle(color: Colors.white38, fontSize: 11),
                              ),
                            ],
                          ),
                        ),

                        // Interactive Support Button & Bell Icon
                        if (!_isSubscribed)
                          ElevatedButton(
                            onPressed: () async {
                              setState(() {
                                _isSubscribed = true;
                                _bellMode = 'PERSONALIZED';
                              });
                              final chId = _resolveChannelId();
                              final appState = Provider.of<AppState>(context, listen: false);
                              final tok = appState.currentUser?.token;
                              if (chId != null && tok != null && tok.isNotEmpty && !tok.startsWith('demo-')) {
                                await appState.api.toggleSubscribe(tok, chId);
                              }
                              await _syncBellMode('PERSONALIZED');
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: const Color(0xFF2563EB),
                                  content: Text('Supporting $authorName! Tap the Bell icon to manage notifications.'),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            ),
                            child: const Text('Support', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          )
                        else ...[
                          OutlinedButton(
                            onPressed: () async {
                              setState(() {
                                _isSubscribed = false;
                                _bellMode = 'NONE';
                              });
                              final chId = _resolveChannelId();
                              final appState = Provider.of<AppState>(context, listen: false);
                              final tok = appState.currentUser?.token;
                              if (chId != null && tok != null && tok.isNotEmpty && !tok.startsWith('demo-')) {
                                await appState.api.toggleSubscribe(tok, chId);
                              }
                              await _syncBellMode('NONE');
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Stopped supporting $authorName')),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white24),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            ),
                            child: const Text('Supporting', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 6),
                          Semantics(
                            button: true,
                            label: 'Notification preferences for $authorName',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: () async {
                                setState(() => _bellMode = 'ALL');
                                await _syncBellMode('ALL');
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: const Color(0xFF10B981),
                                    content: Text('Automatic notifications enabled for $authorName.'),
                                  ),
                                );
                                _showBellOptions(context, authorName);
                              },
                              child: Container(
                                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                                padding: const EdgeInsets.all(10),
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
                              authorAvatar: (video['avatar']?.toString() ?? '').contains('pravatar.cc') ? '' : (video['avatar']?.toString() ?? ''),
                              channelName: video['author']?.toString(),
                              title: video['title']?.toString() ?? 'Video Stream',
                              category: video['category']?.toString() ?? 'General',
                              videoUrl: video['videoUrl']?.toString() ?? '',
                              thumbnailUrl: video['thumbnail']?.toString() ?? '',
                              duration: video['duration']?.toString() ?? '00:00',
                              viewsCount: int.tryParse(video['viewsCount']?.toString() ?? '') ?? 0,
                              likesCount: int.tryParse(video['likesCount']?.toString() ?? '') ?? 0,
                              commentsCount: int.tryParse(video['commentsCount']?.toString() ?? '') ?? 0,
                              sharesCount: int.tryParse(video['sharesCount']?.toString() ?? '') ?? 0,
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
                                        ? (ok ? 'Liked video!' : 'Like saved locally (server unavailable)')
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
                          onTap: () async {
                            final title = video['title']?.toString() ?? 'Video';
                            final id = video['id']?.toString() ?? '';
                            final link = id.isNotEmpty
                                ? 'https://livetracking.amarthikanaa.com/videos/$id'
                                : 'https://livetracking.amarthikanaa.com/';
                            await Clipboard.setData(ClipboardData(text: link));
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Copied link for "$title" to clipboard!'),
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
                    Text(
                      (video['description']?.toString().trim().isNotEmpty == true)
                          ? video['description'].toString().trim()
                          : '${video['title'] ?? 'Video'} — ${video['category'] ?? 'General'}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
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
    return Semantics(
      button: true,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                mainAxisAlignment: MainAxisAlignment.center,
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
          ),
        ),
      ),
    );
  }
}


