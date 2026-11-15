import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import 'hd_camera_screen.dart';

class ShortsFeedScreen extends StatefulWidget {
  final int initialIndex;
  final List<QuickVideoModel>? preloadedShorts;

  const ShortsFeedScreen({super.key, this.initialIndex = 0, this.preloadedShorts});

  @override
  State<ShortsFeedScreen> createState() => _ShortsFeedScreenState();
}

class _ShortsFeedScreenState extends State<ShortsFeedScreen> {
  final ApiClient _api = ApiClient();
  late PageController _pageController;
  List<QuickVideoModel> _shorts = [];
  bool _isLoading = false;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    if (widget.preloadedShorts != null && widget.preloadedShorts!.isNotEmpty) {
      _shorts = List.from(widget.preloadedShorts!);
    } else {
      _loadShorts();
    }
  }

  Future<void> _loadShorts() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final items = await _api.fetchShorts(token: appState.currentUser?.token);
    if (items.isNotEmpty && mounted) {
      setState(() {
        _shorts = items;
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _shorts = [];
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _shorts.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: AppTheme.cosmicAccentPurple)),
      );
    }

    if (_shorts.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          elevation: 0,
          title: const Text('Shorts', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.video_library_outlined, color: Colors.white38, size: 56),
                const SizedBox(height: 12),
                const Text(
                  'No short videos yet',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Record or upload your first short video to get started.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HdCameraScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cosmicAccentPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  icon: const Icon(Icons.videocam_rounded),
                  label: const Text('Create Short Video'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: _shorts.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final short = _shorts[index];
              return _ShortItemView(short: short);
            },
          ),
          // Top Navigation Bar
          Positioned(
            top: 40,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text(
                      'Shorts',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.cosmicAccentPurple,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('REELS ${_currentIndex + 1}/${_shorts.length}', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.camera_alt_outlined, color: Colors.white),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HdCameraScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShortItemView extends StatefulWidget {
  final QuickVideoModel short;

  const _ShortItemView({required this.short});

  @override
  State<_ShortItemView> createState() => _ShortItemViewState();
}

class _ShortItemViewState extends State<_ShortItemView> {
  final ApiClient _api = ApiClient();
  bool _isPlaying = true;

  @override
  Widget build(BuildContext context) {
    final short = widget.short;
    final appState = Provider.of<AppState>(context);

    return GestureDetector(
      onTap: () {
        setState(() => _isPlaying = !_isPlaying);
      },
      onDoubleTap: () async {
        setState(() {
          short.isLiked = !short.isLiked;
          if (short.isLiked) {
            short.likesCount++;
          } else {
            short.likesCount = (short.likesCount > 0 ? short.likesCount - 1 : 0);
          }
        });
        await _api.likeVideo(short.id);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Video / Thumbnail
          Image.network(
            short.thumbnailUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: Colors.black),
          ),

          // Dark Gradient Overlays
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.4),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.85),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),

          // Center Pause Indicator
          if (!_isPlaying)
            const Center(
              child: Icon(Icons.play_circle_fill, color: Colors.white70, size: 64),
            ),

          // Bottom Left Video Details
          Positioned(
            bottom: 30,
            left: 16,
            right: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundImage: NetworkImage(short.authorAvatar),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      short.channelName ?? short.authorName,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () async {
                        setState(() => short.isFollowing = !short.isFollowing);
                        final token = appState.currentUser?.token;
                        if (token != null) await _api.toggleFollow(token, short.authorId);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: short.isFollowing ? Colors.white24 : AppTheme.cosmicAccentPurple,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          short.isFollowing ? 'Following' : 'Follow',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  short.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.music_note, color: Colors.white70, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'Original Audio • ${short.originalLanguage.toUpperCase()}',
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Right Floating Action Column
          Positioned(
            bottom: 30,
            right: 12,
            child: Column(
              children: [
                // Like Button
                IconButton(
                  icon: Icon(
                    short.isLiked ? Icons.favorite : Icons.favorite_border,
                    color: short.isLiked ? Colors.redAccent : Colors.white,
                    size: 32,
                  ),
                  onPressed: () async {
                    setState(() {
                      short.isLiked = !short.isLiked;
                      if (short.isLiked) {
                        short.likesCount++;
                      } else {
                        short.likesCount = (short.likesCount > 0 ? short.likesCount - 1 : 0);
                      }
                    });
                    await _api.likeVideo(short.id);
                  },
                ),
                Text('${short.likesCount}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                const SizedBox(height: 14),

                // Comment Button
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 28),
                  onPressed: () => _showCommentsSheet(context, short),
                ),
                Text('${short.commentsCount}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                const SizedBox(height: 14),

                // Share Button
                IconButton(
                  icon: const Icon(Icons.send_rounded, color: Colors.white, size: 28),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Video link copied to clipboard!')),
                    );
                  },
                ),
                Text('${short.sharesCount}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                const SizedBox(height: 14),

                // Save / Bookmark
                IconButton(
                  icon: Icon(
                    short.isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: short.isSaved ? AppTheme.cosmicAccentCyan : Colors.white,
                    size: 28,
                  ),
                  onPressed: () async {
                    setState(() => short.isSaved = !short.isSaved);
                    final token = appState.currentUser?.token;
                    if (token != null) await _api.toggleSaveContent(token, 'Quick', short.id);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCommentsSheet(BuildContext context, QuickVideoModel short) {
    final textController = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cosmicCardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(2)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${short.commentsCount} Comments', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                      IconButton(icon: const Icon(Icons.close, color: Colors.white70), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                ),
                const Divider(color: AppTheme.cosmicCardBorder, height: 1),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildCommentItem('Farhana Tech', 'https://i.pravatar.cc/150?img=9', 'This is amazing content! Keep it up 🔥', '2h ago'),
                      _buildCommentItem('Rider Hridoy', 'https://i.pravatar.cc/150?img=2', 'Loved the translation accuracy! 🇧🇩 -> 🇺🇸', '1h ago'),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 8,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 12,
                  ),
                  decoration: const BoxDecoration(
                    color: AppTheme.cosmicBackground,
                    border: Border(top: BorderSide(color: AppTheme.cosmicCardBorder)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: textController,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Add a comment...',
                            hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                            filled: true,
                            fillColor: AppTheme.cosmicCardBg,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.send, color: AppTheme.cosmicAccentPurple),
                        onPressed: () async {
                          if (textController.text.trim().isNotEmpty) {
                            final navigator = Navigator.of(context);
                            await _api.postVideoComment(short.id, textController.text.trim(), null);
                            textController.clear();
                            navigator.pop();
                          }
                        },
                      ),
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

  Widget _buildCommentItem(String author, String avatar, String comment, String time) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(radius: 16, backgroundImage: NetworkImage(avatar)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(author, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 6),
                    Text(time, style: const TextStyle(color: Colors.white38, fontSize: 10)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(comment, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
