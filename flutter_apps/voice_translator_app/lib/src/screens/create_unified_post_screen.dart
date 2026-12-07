import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import 'live_stream_broadcast_screen.dart';
import '../config.dart';
import '../models.dart';
import '../services/platform_audio_bridge.dart';
import 'hd_camera_screen.dart';

class CreateUnifiedPostScreen extends StatefulWidget {
  final int initialTabIndex; // 0: Post (Normal), 1: Video (Thumbnail)
  final String? initialVideoUrl;
  final String? initialThumbnailUrl;

  const CreateUnifiedPostScreen({
    super.key,
    this.initialTabIndex = 0,
    this.initialVideoUrl,
    this.initialThumbnailUrl,
  });

  @override
  State<CreateUnifiedPostScreen> createState() => _CreateUnifiedPostScreenState();
}

class _CreateUnifiedPostScreenState extends State<CreateUnifiedPostScreen> with SingleTickerProviderStateMixin {
  final ApiClient _api = ApiClient();
  late TabController _tabController;

  // Mode 1: Normal Post Controllers
  final TextEditingController _postContentController = TextEditingController();
  final TextEditingController _pollOption1 = TextEditingController();
  final TextEditingController _pollOption2 = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  String _selectedPrivacy = 'Public';
  String _selectedFilterGroup = 'All';
  String _selectedFilter = 'Original';
  String? _postAttachedImageUrl;
  String? _postAttachedVideoUrl;
  bool _showPollFields = false;
  bool _showLocationField = false;

  static const Map<String, List<String>> _filterGroups = {
    'All': [
      'Original',
      'Fair & Lovely ✨',
      'Natural Glow',
      'Cyberpunk 🎬',
      'Teal & Orange',
      'Golden Hour 🌅',
      'Vivid Pop 🌈',
      'Vintage 90s',
      'Noir B&W',
    ],
    '✨ Beauty & Fair': [
      'Original',
      'Fair & Lovely ✨',
      'Natural Glow',
      'Soft Porcelain',
    ],
    '🎬 Cinematic': [
      'Original',
      'Cyberpunk 🎬',
      'Teal & Orange',
      'Noir B&W',
    ],
    '🌅 Warm & Sunset': [
      'Original',
      'Golden Hour 🌅',
      'Warm Sunset',
    ],
    '🌈 Vibrant & Retro': [
      'Original',
      'Vivid Pop 🌈',
      'Vintage 90s',
    ],
  };

  ColorFilter _getColorFilterForName(String name) {
    if (name.contains('Fair') || name.contains('Glow') || name.contains('Porcelain')) {
      return const ColorFilter.matrix(<double>[
        1.12, 0.04, 0.02, 0, 14,
        0.02, 1.10, 0.03, 0, 12,
        0.02, 0.04, 1.12, 0, 14,
        0,    0,    0,    1, 0,
      ]);
    }
    if (name.contains('Cyberpunk') || name.contains('Teal')) {
      return const ColorFilter.matrix(<double>[
        1.20, -0.05, 0.15, 0, 0,
        0.00, 1.05,  0.10, 0, 0,
        0.10, 0.15,  1.30, 0, 10,
        0,    0,     0,    1, 0,
      ]);
    }
    if (name.contains('Golden') || name.contains('Warm')) {
      return const ColorFilter.matrix(<double>[
        1.18, 0.08, 0.00, 0, 12,
        0.04, 1.06, 0.00, 0, 6,
        0.00, 0.00, 0.88, 0, 0,
        0,    0,    0,    1, 0,
      ]);
    }
    if (name.contains('Vivid')) {
      return const ColorFilter.matrix(<double>[
        1.25, -0.08, -0.08, 0, 4,
        -0.08, 1.25, -0.08, 0, 4,
        -0.08, -0.08, 1.25, 0, 4,
        0,     0,     0,    1, 0,
      ]);
    }
    if (name.contains('Vintage')) {
      return const ColorFilter.matrix(<double>[
        0.393, 0.769, 0.189, 0, 0,
        0.349, 0.686, 0.168, 0, 0,
        0.272, 0.534, 0.131, 0, 0,
        0,     0,     0,     1, 0,
      ]);
    }
    if (name.contains('Noir')) {
      return const ColorFilter.matrix(<double>[
        0.33, 0.59, 0.11, 0, 0,
        0.33, 0.59, 0.11, 0, 0,
        0.33, 0.59, 0.11, 0, 0,
        0,    0,    0,    1, 0,
      ]);
    }
    return const ColorFilter.mode(Colors.transparent, BlendMode.dst);
  }

  // Mode 2: Video Post (YouTube Style) Controllers
  final TextEditingController _videoTitleController = TextEditingController();
  final TextEditingController _videoDescController = TextEditingController();
  final TextEditingController _seriesNameController = TextEditingController();
  final TextEditingController _episodeNumberController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();

  String _videoCategory = 'Drama';
  String? _videoUrl;
  String? _thumbnailUrl;
  bool _allowComments = true;
  bool _allowDuet = true;
  bool _isDramaSeries = false;
  bool _isPublishing = false;
  bool _hasCustomThumbnail = false;

  final List<String> _categories = ['Drama', 'Vlog', 'Entertainment', 'Education', 'Music', 'Comedy', 'Tech'];

  final List<String> _thumbnailPresets = [
    'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1475721027785-f74eccf877e2?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=800&q=80',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
    _videoUrl = widget.initialVideoUrl;
    _thumbnailUrl = widget.initialThumbnailUrl;
    _hasCustomThumbnail = widget.initialThumbnailUrl != null;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _postContentController.dispose();
    _pollOption1.dispose();
    _pollOption2.dispose();
    _locationController.dispose();
    _videoTitleController.dispose();
    _videoDescController.dispose();
    _seriesNameController.dispose();
    _episodeNumberController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Action Handlers
  // ---------------------------------------------------------------------------
  Future<void> _publishNormalPost() async {
    final text = _postContentController.text.trim();
    if (text.isEmpty && _postAttachedImageUrl == null && _postAttachedVideoUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write something or attach photo/video to post.')),
      );
      return;
    }

    setState(() => _isPublishing = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;

    PostModel? createdPost;
    final pollOptions = _showPollFields
        ? [_pollOption1.text.trim(), _pollOption2.text.trim()].where((o) => o.isNotEmpty).toList()
        : <String>[];
    final hasPoll = _showPollFields && pollOptions.isNotEmpty;
    if (token != null) {
      createdPost = await _api.createPost(
        token,
        content: text.isEmpty ? (hasPoll ? 'Poll: ${pollOptions.join(" vs ")}' : 'Shared a video post') : text,
        imageUrl: _postAttachedImageUrl,
        mediaUrlsJson: _postAttachedVideoUrl != null ? jsonEncode([_postAttachedVideoUrl]) : null,
        postType: _postAttachedVideoUrl != null ? 'video' : (hasPoll ? 'Poll' : 'normal'),
        pollDataJson: hasPoll
            ? jsonEncode({'options': pollOptions, 'votes': <String, int>{}})
            : null,
        privacy: _selectedPrivacy,
        filterConfig: _selectedFilter,
        locationName: _locationController.text.trim().isNotEmpty ? _locationController.text.trim() : null,
      );
      if (createdPost == null) {
        if (mounted) {
          setState(() => _isPublishing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: Color(0xFFEF4444),
              content: Text('Failed to publish post. Please try again.'),
            ),
          );
        }
        return;
      }
    }

    if (_postAttachedVideoUrl != null) {
      final newVideo = FullVideoModel(
        id: 'normal-vid-${DateTime.now().millisecondsSinceEpoch}',
        authorId: appState.currentUser?.userId ?? 'me',
        authorName: appState.currentUser?.displayName ?? 'Creator',
        authorAvatar: '',
        title: text.isNotEmpty ? text : 'Direct Video Post',
        description: text,
        category: 'Vlog',
        videoUrl: _postAttachedVideoUrl!,
        thumbnailUrl: _postAttachedImageUrl ?? '',
        duration: '01:15',
        viewsCount: 0,
        likesCount: 0,
        commentsCount: 0,
        sharesCount: 0,
        createdAt: DateTime.now(),
      );
      appState.addUploadedVideo(newVideo);
    }

    if (mounted) {
      setState(() => _isPublishing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF2563EB),
          content: Text('Post published successfully! 🎉'),
        ),
      );
      Navigator.pop(context, true);
    }
  }

  Future<void> _publishVideoPost() async {
    final title = _videoTitleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a video title.')),
      );
      return;
    }

    setState(() => _isPublishing = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;

    final tags = _tagsController.text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    // Natural video frame fallback if no custom thumbnail was added:
    final effectiveThumbnail = (_hasCustomThumbnail && _thumbnailUrl != null)
        ? _thumbnailUrl!
        : '';

    FullVideoModel? uploadedVideo;
    if (token != null && !token.startsWith('demo-')) {
      uploadedVideo = await _api.createVideoUploadReturningModel(
        token,
        title: title,
        description: _videoDescController.text.trim(),
        videoType: 'Full',
        category: _videoCategory,
        videoUrl: _videoUrl,
        thumbnailUrl: effectiveThumbnail.isNotEmpty ? effectiveThumbnail : null,
        duration: '00:00',
        tagsJson: jsonEncode(tags),
      );
      if (uploadedVideo == null) {
        if (mounted) {
          setState(() => _isPublishing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: Color(0xFFEF4444),
              content: Text('Failed to upload video. Please try again.'),
            ),
          );
        }
        return;
      }
    }

    // Also add to local app state so it immediately displays everywhere
    final newVideo = uploadedVideo ?? FullVideoModel(
      id: 'custom-vid-${DateTime.now().millisecondsSinceEpoch}',
      authorId: appState.currentUser?.userId ?? 'me',
      authorName: appState.currentUser?.displayName ?? 'Creator',
      authorAvatar: '',
      title: title,
      description: _videoDescController.text.trim(),
      category: _videoCategory,
      videoUrl: _videoUrl ?? '',
      thumbnailUrl: effectiveThumbnail,
      duration: '00:00',
      viewsCount: 0,
      likesCount: 0,
      commentsCount: 0,
      sharesCount: 0,
      createdAt: DateTime.now(),
      seriesName: _isDramaSeries ? _seriesNameController.text.trim() : null,
      episodeNumber: _isDramaSeries ? int.tryParse(_episodeNumberController.text.trim()) : null,
      episodeLabel: _isDramaSeries ? 'Episode ${_episodeNumberController.text.trim()}' : null,
      allowComments: _allowComments,
      allowDuet: _allowDuet,
      tags: tags,
    );

    appState.addUploadedVideo(newVideo);

    if (mounted) {
      setState(() => _isPublishing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF10B981),
          content: Text('Video published successfully! 🎬'),
        ),
      );
      Navigator.pop(context, true);
    }
  }

  void _showThumbnailPickerModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1B38),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Select Thumbnail (Optional)',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white60, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose a custom cover thumbnail or post video directly with its natural frame:',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 12),

              // Option to Clear / Use Natural Video Frame (Requirement 7)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: !_hasCustomThumbnail ? const Color(0xFF10B981) : Colors.white12,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 20),
                ),
                title: const Text(
                  'Original Video Frame (No custom thumbnail needed)',
                  style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Post video directly with its natural auto-captured frame',
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
                trailing: !_hasCustomThumbnail
                    ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 22)
                    : null,
                onTap: () {
                  setState(() {
                    _hasCustomThumbnail = false;
                    _thumbnailUrl = null;
                  });
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Video will be posted with natural frame (No thumbnail).')),
                  );
                },
              ),
              const Divider(color: Colors.white12),
              const SizedBox(height: 6),

              // Thumbnail horizontal selector
              SizedBox(
                height: 110,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _thumbnailPresets.length,
                  itemBuilder: (c, idx) {
                    final img = _thumbnailPresets[idx];
                    final isSel = _hasCustomThumbnail && _thumbnailUrl == img;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _hasCustomThumbnail = true;
                          _thumbnailUrl = img;
                        });
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        width: 160,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSel ? const Color(0xFF00C6FF) : Colors.white24,
                            width: isSel ? 2.5 : 1,
                          ),
                          image: DecorationImage(image: NetworkImage(img), fit: BoxFit.cover),
                        ),
                        child: isSel
                            ? Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: Colors.black.withValues(alpha: 0.4),
                                ),
                                child: const Center(
                                  child: Icon(Icons.check_circle, color: Color(0xFF00C6FF), size: 28),
                                ),
                              )
                            : null,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // Camera or custom capture option
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.camera_alt, color: Color(0xFF00C6FF), size: 18),
                      label: const Text('Camera Frame', style: TextStyle(color: Colors.white, fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF00C6FF)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final result = await Navigator.of(context).push<Map<String, dynamic>>(
                          MaterialPageRoute(builder: (_) => const HdCameraScreen(initialCaptureMode: 'PHOTO')),
                        );
                        if (result != null && result['url'] != null && mounted) {
                          setState(() {
                            _hasCustomThumbnail = true;
                            _thumbnailUrl = result['url'].toString();
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.photo_library, color: Colors.white, size: 18),
                      label: const Text('Gallery', style: TextStyle(color: Colors.white, fontSize: 12)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7C3AED),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        setState(() {
                          _hasCustomThumbnail = true;
                          _thumbnailUrl = _thumbnailPresets[1];
                        });
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Thumbnail selected from gallery!')),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _tabController.index == 0 ? 'Create Post' : 'Create Video Post',
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white12),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.edit_note_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('Post'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.ondemand_video_rounded, size: 19),
                      SizedBox(width: 8),
                      Text('Video'),
                    ],
                  ),
                ),
              ],
              onTap: (index) => setState(() {}),
            ),
          ),
        ),
      ),
      body: _isPublishing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFF00C6FF)),
                  SizedBox(height: 16),
                  Text('Publishing post... Please wait', style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildNormalPostView(),
                _buildVideoPostView(),
              ],
            ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREEN #7: CREATE POST (NORMAL)
  // ---------------------------------------------------------------------------
  Widget _buildNormalPostView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author Header Row
          Consumer<AppState>(
            builder: (context, state, _) {
              final user = state.currentUser;
              final displayName = user?.displayName ?? 'SkayHigh User';
              final avatarUrl = user?.avatarUrl ?? '';
              final hasAvatar = avatarUrl.isNotEmpty && !avatarUrl.contains('pravatar.cc');
              final letter = displayName.trim().isNotEmpty ? displayName.trim()[0].toUpperCase() : 'U';
              return Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: const Color(0xFF2563EB),
                    backgroundImage: hasAvatar ? NetworkImage(avatarUrl) : null,
                    child: !hasAvatar
                        ? Text(letter, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.public, color: Color(0xFF38BDF8), size: 12),
                            const SizedBox(width: 4),
                            Text(
                              _selectedPrivacy,
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                            const Icon(Icons.arrow_drop_down, color: Colors.white70, size: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // "What's on your mind?" Input Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: TextField(
              controller: _postContentController,
              maxLines: 6,
              style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
              decoration: const InputDecoration(
                hintText: "What's on your mind? Share your story...",
                hintStyle: TextStyle(color: Colors.white38, fontSize: 14),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Attached Image or Direct Video Preview if available
          if (_postAttachedImageUrl != null || _postAttachedVideoUrl != null)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _postAttachedImageUrl != null
                      ? ColorFiltered(
                          colorFilter: _getColorFilterForName(_selectedFilter),
                          child: Image.network(
                            _postAttachedImageUrl!,
                            height: 185,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Container(
                          height: 185,
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: const Center(
                            child: Icon(Icons.videocam_rounded, color: Color(0xFF38BDF8), size: 48),
                          ),
                        ),
                ),
                if (_postAttachedVideoUrl != null)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.videocam_rounded, color: Colors.white, size: 14),
                          SizedBox(width: 5),
                          Text(
                            'Original Video Attached (No Thumbnail Needed)',
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF38BDF8), width: 0.8),
                    ),
                    child: Text(
                      'Filter: $_selectedFilter',
                      style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 10.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _postAttachedImageUrl = null;
                      _postAttachedVideoUrl = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: const Icon(Icons.close, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ],
            ),

          if (_showPollFields) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(14)),
              child: Column(
                children: [
                  TextField(controller: _pollOption1, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Option 1', hintStyle: TextStyle(color: Colors.white38))),
                  TextField(controller: _pollOption2, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Option 2', hintStyle: TextStyle(color: Colors.white38))),
                ],
              ),
            ),
          ],

          if (_showLocationField) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _locationController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.location_on, color: Colors.redAccent),
                hintText: 'Add Location (e.g. Dhaka, Bangladesh)',
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Filter Group & Visual Filter Studio (Req 8)
          _buildFilterGroupStudio(),
          const SizedBox(height: 16),

          // Attachments Row (Photo, Video, Live, Poll)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _buildAttachmentAction(
                    icon: Icons.image_rounded,
                    iconColor: const Color(0xFF10B981),
                    label: 'Photo',
                    onTap: () async {
                      final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                      setState(() => _isPublishing = true);
                      final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
                        uploadUrl: AppConfig.api('/api/media/upload').toString(),
                        token: token,
                        accept: 'image/*',
                      );
                      if (!mounted) return;
                      setState(() => _isPublishing = false);
                      if (picked != null && picked.dataUrl.isNotEmpty) {
                        setState(() {
                          _postAttachedImageUrl = picked.dataUrl;
                        });
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Could not upload photo from gallery. Please try again.')),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 14),
                  _buildAttachmentAction(
                    icon: Icons.videocam_rounded,
                    iconColor: const Color(0xFF38BDF8),
                    label: 'Direct Video',
                    onTap: () async {
                      final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                      setState(() => _isPublishing = true);
                      final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
                        uploadUrl: AppConfig.api('/api/media/upload').toString(),
                        token: token,
                        accept: 'video/*',
                      );
                      if (!mounted) return;
                      setState(() => _isPublishing = false);
                      if (picked != null && picked.dataUrl.isNotEmpty) {
                        setState(() {
                          _postAttachedVideoUrl = picked.dataUrl;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF10B981),
                            content: Text('Attached video: ${picked.name}'),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Could not upload video from gallery. Please try again.')),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 14),
                  _buildAttachmentAction(
                    icon: Icons.sensors_rounded,
                    iconColor: const Color(0xFFEF4444),
                    label: 'Live',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LiveStreamBroadcastScreen(title: 'Live Broadcast')),
                      );
                    },
                  ),
                  const SizedBox(width: 14),
                  _buildAttachmentAction(
                    icon: Icons.poll_rounded,
                    iconColor: const Color(0xFFF59E0B),
                    label: 'Poll',
                    onTap: () => setState(() => _showPollFields = !_showPollFields),
                  ),
                  const SizedBox(width: 14),
                  _buildAttachmentAction(
                    icon: Icons.location_on_rounded,
                    iconColor: const Color(0xFFEC4899),
                    label: 'Location',
                    onTap: () => setState(() => _showLocationField = !_showLocationField),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Visibility Setting
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.visibility_outlined, color: Colors.white70, size: 20),
                    SizedBox(width: 10),
                    Text('Visibility', style: TextStyle(color: Colors.white, fontSize: 14)),
                  ],
                ),
                DropdownButton<String>(
                  value: _selectedPrivacy,
                  dropdownColor: const Color(0xFF1E293B),
                  underline: const SizedBox(),
                  style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 13),
                  items: ['Public', 'Subscribers', 'Friends', 'OnlyMe']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedPrivacy = val ?? 'Public'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Post Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
              ),
              onPressed: _publishNormalPost,
              child: const Text('Post', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREEN #8: CREATE VIDEO POST (THUMBNAIL) - YOUTUBE STYLE
  // ---------------------------------------------------------------------------
  Widget _buildVideoPostView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Video Preview & Optional Thumbnail Selector (Req 7: Post Video As-Is without mandatory thumbnail)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF064E3B).withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Normal Video Mode: Thumbnail is optional! You can post your video directly as it is.',
                    style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ),
                if (_hasCustomThumbnail)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _hasCustomThumbnail = false;
                        _thumbnailUrl = null;
                      });
                    },
                    child: const Text('Use Original Video', style: TextStyle(color: Color(0xFF34D399), fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _showThumbnailPickerModal,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ColorFiltered(
                colorFilter: _getColorFilterForName(_selectedFilter),
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _hasCustomThumbnail ? const Color(0xFF38BDF8) : Colors.white24,
                      width: 1.5,
                    ),
                    gradient: (_hasCustomThumbnail && _thumbnailUrl != null && _thumbnailUrl!.isNotEmpty)
                        ? null
                        : const LinearGradient(
                            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    image: (_hasCustomThumbnail && _thumbnailUrl != null && _thumbnailUrl!.isNotEmpty)
                        ? DecorationImage(
                            image: NetworkImage(_thumbnailUrl!),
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
                            colors: [Colors.black.withValues(alpha: 0.2), Colors.black.withValues(alpha: 0.6)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _hasCustomThumbnail ? const Color(0xFF2563EB) : const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _hasCustomThumbnail ? Icons.image_rounded : Icons.videocam_rounded,
                                color: Colors.white,
                                size: 13,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _hasCustomThumbnail ? 'Custom Thumbnail' : 'Original Video Frame (No Thumbnail)',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black87.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFF00C6FF), width: 1.2),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_hasCustomThumbnail ? Icons.edit : Icons.add_photo_alternate_rounded, color: const Color(0xFF00C6FF), size: 16),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _hasCustomThumbnail ? 'Change Thumbnail' : 'Add Custom Thumbnail (Optional)',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 10,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(6)),
                          child: Text('Filter: $_selectedFilter', style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      Positioned(
                        bottom: 10,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(6)),
                          child: Text(
                            _videoUrl != null && _videoUrl!.isNotEmpty ? 'Video Ready' : 'No Video Selected',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.video_library_rounded, color: Color(0xFF38BDF8)),
              label: Text(
                _videoUrl != null && _videoUrl!.isNotEmpty
                    ? 'Change Video from Gallery'
                    : 'Select Video from Gallery',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF38BDF8)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _isPublishing
                  ? null
                  : () async {
                      final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                      setState(() => _isPublishing = true);
                      final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
                        uploadUrl: AppConfig.api('/api/media/upload').toString(),
                        token: token,
                        accept: 'video/*',
                      );
                      if (!mounted) return;
                      setState(() => _isPublishing = false);
                      if (picked != null && picked.dataUrl.isNotEmpty) {
                        setState(() => _videoUrl = picked.dataUrl);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF10B981),
                            content: Text('Video uploaded: ${picked.name}'),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Could not upload video from gallery. Please try again.')),
                        );
                      }
                    },
            ),
          ),
          const SizedBox(height: 14),
          _buildFilterGroupStudio(),
          const SizedBox(height: 16),

          // 2. Video Title Field
          const Text('Video Title', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          TextField(
            controller: _videoTitleController,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'e.g. My Travel Vlog | Episode 1',
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
              filled: true,
              fillColor: const Color(0xFF1E293B),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 14),

          // 3. Drama Series & Episode Section
          Row(
            children: [
              Checkbox(
                value: _isDramaSeries,
                activeColor: const Color(0xFF7C3AED),
                onChanged: (val) => setState(() => _isDramaSeries = val ?? true),
              ),
              const Expanded(
                child: Text(
                  'Drama Series / Episode Sequence',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (_isDramaSeries) ...[
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _seriesNameController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: 'Series Name',
                      labelStyle: const TextStyle(color: Colors.white60, fontSize: 12),
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _episodeNumberController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: 'Episode No.',
                      labelStyle: const TextStyle(color: Colors.white60, fontSize: 12),
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],

          // 4. Video Description
          const Text('Description', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          TextField(
            controller: _videoDescController,
            maxLines: 3,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Describe your video and story...',
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
              filled: true,
              fillColor: const Color(0xFF1E293B),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          const SizedBox(height: 14),

          // 5. Tags / Hashtags
          const Text('Tags & Hashtags', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          TextField(
            controller: _tagsController,
            style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 13),
            decoration: InputDecoration(
              hintText: '#Drama #BanglaNatok #DramaSeries',
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
              filled: true,
              fillColor: const Color(0xFF1E293B),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          const SizedBox(height: 14),

          // Category Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Category', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: _videoCategory,
                dropdownColor: const Color(0xFF1E293B),
                underline: const SizedBox(),
                style: const TextStyle(color: Color(0xFF00C6FF), fontWeight: FontWeight.bold, fontSize: 13),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (val) => setState(() => _videoCategory = val ?? 'Drama'),
              ),
            ],
          ),
          const Divider(color: Colors.white12, height: 24),

          // 6. Settings Switches (Allow Comments, Allow Duet/Remix)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow Comments', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: const Text('Allow viewers to leave comments and feedback', style: TextStyle(color: Colors.white54, fontSize: 11)),
            value: _allowComments,
            activeColor: const Color(0xFF2563EB),
            onChanged: (val) => setState(() => _allowComments = val),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow Duet / Remix', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: const Text('Allow others to create remixes and reactions with this video', style: TextStyle(color: Colors.white54, fontSize: 11)),
            value: _allowDuet,
            activeColor: const Color(0xFF2563EB),
            onChanged: (val) => setState(() => _allowDuet = val),
          ),
          const SizedBox(height: 24),

          // 7. Post Video Button (Matching Screen 8)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
              ),
              onPressed: _publishVideoPost,
              child: const Text('Post Video', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildFilterGroupStudio() {
    final activeFilters = _filterGroups[_selectedFilterGroup] ?? _filterGroups['All']!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_fix_high_rounded, color: Color(0xFF38BDF8), size: 16),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Filter Group & Visual Effects',
                  style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _selectedFilter,
                  style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 10.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // 1. Filter Group Category Pills
          SizedBox(
            height: 32,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _filterGroups.keys.map((group) {
                final isSelectedGroup = _selectedFilterGroup == group;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFilterGroup = group;
                        final list = _filterGroups[group]!;
                        if (!list.contains(_selectedFilter) && list.length > 1) {
                          _selectedFilter = list[1];
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: isSelectedGroup
                            ? const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF2563EB)])
                            : null,
                        color: isSelectedGroup ? null : const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelectedGroup ? const Color(0xFF38BDF8) : Colors.white24,
                        ),
                      ),
                      child: Text(
                        group,
                        style: TextStyle(
                          color: isSelectedGroup ? Colors.white : Colors.white70,
                          fontSize: 11,
                          fontWeight: isSelectedGroup ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          // 2. Individual Visual Filter Presets inside selected Filter Group
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: activeFilters.length,
              itemBuilder: (context, idx) {
                final filterName = activeFilters[idx];
                final isSel = _selectedFilter == filterName;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filterName),
                    selected: isSel,
                    onSelected: (_) => setState(() => _selectedFilter = filterName),
                    selectedColor: const Color(0xFF0284C7),
                    backgroundColor: const Color(0xFF0F172A),
                    labelStyle: TextStyle(
                      color: isSel ? Colors.white : Colors.white70,
                      fontSize: 11.5,
                      fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: isSel ? const Color(0xFF38BDF8) : Colors.white12),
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

  Widget _buildAttachmentAction({
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
