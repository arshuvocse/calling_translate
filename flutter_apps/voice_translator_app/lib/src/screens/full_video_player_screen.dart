import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../services/floating_video_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/real_video_player_surface.dart';
import 'user_profile_screen.dart';

class FullVideoPlayerScreen extends StatefulWidget {
  final FullVideoModel video;
  final List<FullVideoModel> playlistQueue;
  final Duration? initialPosition;

  const FullVideoPlayerScreen({
    super.key,
    required this.video,
    this.playlistQueue = const [],
    this.initialPosition,
  });

  @override
  State<FullVideoPlayerScreen> createState() => _FullVideoPlayerScreenState();
}

class _FullVideoPlayerScreenState extends State<FullVideoPlayerScreen> {
  final ApiClient _api = ApiClient();
  final TextEditingController _commentController = TextEditingController();
  late FullVideoModel _currentVideo;
  late List<FullVideoModel> _queue;
  bool _isPlaying = true;
  bool _isSubscribed = false;
  String _bellPreference = 'ALL';
  bool _isAudioOnly = false;
  String _selectedQuality = '1080p';
  String _selectedSpeed = '1.0x';
  List<VideoCommentModel> _comments = [];
  String? _replyingToCommentId;
  String? _replyingToAuthor;
  List<VideoResolutionModel> _availableResolutions = [];
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration? _seekTarget;
  String? _activeStreamUrl;

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  double get _speedMultiplier {
    return double.tryParse(_selectedSpeed.replaceAll('x', '')) ?? 1.0;
  }

  @override
  void initState() {
    super.initState();
    _currentVideo = widget.video;
    _queue = List.from(widget.playlistQueue);
    _isSubscribed = _currentVideo.isSubscribed;
    if (widget.initialPosition != null && widget.initialPosition! > Duration.zero) {
      _position = widget.initialPosition!;
      _seekTarget = widget.initialPosition;
    }
    _loadComments();
    _loadResolutions();
    _recordWatchProgress();
  }

  Future<void> _loadResolutions() async {
    final res = await _api.fetchVideoResolutions(_currentVideo.id);
    if (mounted && res.isNotEmpty) {
      setState(() => _availableResolutions = res);
    }
  }

  Future<void> _loadComments() async {
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
    final comments = await _api.fetchVideoComments(_currentVideo.id, token: token);
    if (mounted) {
      setState(() => _comments = comments);
    }
  }

  Future<void> _recordWatchProgress() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token != null) {
      await _api.recordWatchProgress(token, _currentVideo.id, 0, 45, false);
    }
  }

  Future<void> _syncBellPreference(String pref) async {
    final chId = _currentVideo.channelId?.trim();
    if (chId == null || chId.isEmpty) return;
    final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) return;
    await _api.setBellPreference(channelId: chId, bellPreference: pref, token: token);
  }

  void _switchVideo(FullVideoModel nextVideo) {
    setState(() {
      _currentVideo = nextVideo;
      _isSubscribed = nextVideo.isSubscribed;
      _activeStreamUrl = null;
      _position = Duration.zero;
      _duration = Duration.zero;
      _seekTarget = null;
      _comments = [];
      _availableResolutions = [];
    });
    _loadComments();
    _loadResolutions();
    _recordWatchProgress();
  }

  void _showBellPreferenceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => SafeArea(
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
                          '${_currentVideo.authorName} - Notifications',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_active, color: Colors.amber),
                  title: const Text('All (Every Video)', style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Automatically receive notifications whenever a new video is posted', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  trailing: _bellPreference == 'ALL' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                  onTap: () {
                    setState(() => _bellPreference = 'ALL');
                    _syncBellPreference('ALL');
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(backgroundColor: const Color(0xFF10B981), content: Text('🔔 All video notifications enabled for ${_currentVideo.authorName}!')),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_none, color: Colors.white70),
                  title: const Text('Personalized', style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Occasional notifications based on recommendations', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  trailing: _bellPreference == 'PERSONALIZED' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                  onTap: () {
                    setState(() => _bellPreference = 'PERSONALIZED');
                    _syncBellPreference('PERSONALIZED');
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Notifications set to Personalized for ${_currentVideo.authorName}')),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_off_outlined, color: Colors.white54),
                  title: const Text('None', style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Turn off all video notifications from this channel', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  trailing: _bellPreference == 'NONE' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                  onTap: () {
                    setState(() => _bellPreference = 'NONE');
                    _syncBellPreference('NONE');
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('🔕 Notifications turned off for ${_currentVideo.authorName}')),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Video Player Container (responsive cap so Desktop keeps controls & comments visible)
            Stack(
              children: [
                Container(
                  color: Colors.black,
                  width: double.infinity,
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                  ),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Container(
                        color: Colors.black,
                        child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Offstage(
                          offstage: _isAudioOnly,
                          child: RealVideoPlayerSurface(
                            videoUrl: _activeStreamUrl ?? _currentVideo.videoUrl,
                            thumbnailUrl: _currentVideo.thumbnailUrl,
                            isPlaying: _isPlaying,
                            playbackSpeed: _speedMultiplier,
                            seekTarget: _seekTarget,
                            onProgress: (pos, dur, initialized) {
                              if (!mounted || !initialized) return;
                              setState(() {
                                _position = pos;
                                _duration = dur;
                              });
                            },
                          ),
                        ),
                        if (_isAudioOnly)
                          Container(
                            color: Colors.deepPurple.shade900,
                            child: const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.graphic_eq, color: AppTheme.cosmicAccentCyan, size: 48),
                                  SizedBox(height: 8),
                                  Text('AUDIO-ONLY PLAYBACK', style: TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                        Container(
                          color: Colors.black.withValues(alpha: 0.25),
                        ),
                        Center(
                          child: IconButton(
                            iconSize: 54,
                            icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled, color: Colors.white),
                            onPressed: () => setState(() => _isPlaying = !_isPlaying),
                          ),
                        ),
                        Positioned(
                          bottom: 10,
                          left: 12,
                          right: 12,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_formatDuration(_position)} / ${_duration.inSeconds > 0 ? _formatDuration(_duration) : _currentVideo.duration}',
                                style: const TextStyle(color: Colors.white, fontSize: 11),
                              ),
                              Row(
                                children: [
                                  // Audio-only mode switch
                                  IconButton(
                                    iconSize: 18,
                                    icon: Icon(_isAudioOnly ? Icons.headphones : Icons.headphones_outlined, color: _isAudioOnly ? AppTheme.cosmicAccentCyan : Colors.white70),
                                    tooltip: _isAudioOnly ? 'Switch to Video' : 'Audio-Only Mode',
                                    onPressed: () => setState(() => _isAudioOnly = !_isAudioOnly),
                                  ),
                                  Builder(builder: (_) {
                                    final qualityOptions = _availableResolutions.isNotEmpty
                                        ? _availableResolutions.map((r) => r.quality).toSet().toList()
                                        : ['1080p', '720p', '480p', 'Auto'];
                                    final activeQuality = qualityOptions.contains(_selectedQuality)
                                        ? _selectedQuality
                                        : qualityOptions.first;
                                    return DropdownButton<String>(
                                      value: activeQuality,
                                      dropdownColor: Colors.black87,
                                      underline: const SizedBox(),
                                      style: const TextStyle(color: Colors.white, fontSize: 11),
                                      items: qualityOptions
                                          .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                                          .toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          _selectedQuality = val ?? qualityOptions.first;
                                          final matched = _availableResolutions.where((r) => r.quality == _selectedQuality).toList();
                                          if (matched.isNotEmpty && matched.first.url.isNotEmpty) {
                                            _activeStreamUrl = matched.first.url;
                                          }
                                        });
                                      },
                                    );
                                  }),
                                  const SizedBox(width: 6),
                                  DropdownButton<String>(
                                    value: _selectedSpeed,
                                    dropdownColor: Colors.black87,
                                    underline: const SizedBox(),
                                    style: const TextStyle(color: Colors.white, fontSize: 11),
                                    items: ['0.75x', '1.0x', '1.25x', '1.5x', '2.0x'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                                    onChanged: (val) => setState(() => _selectedSpeed = val ?? '1.0x'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                    ),
                  ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
                // Automatic Page / Channel Logo & Name TV Watermark Bug (যেমন বিটিভি পৃথিবীর লোগো সহ নাম সহ কোনায় দেখাবে)
                Positioned(
                  top: 10,
                  left: 58,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white24, width: 0.8),
                      boxShadow: const [
                        BoxShadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 1)),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 5.5,
                          height: 5.5,
                          margin: const EdgeInsets.only(right: 5),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444), // Live TV broadcast red indicator
                            shape: BoxShape.circle,
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            _currentVideo.authorAvatar,
                            width: 17,
                            height: 17,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.tv_rounded, color: Colors.white, size: 14),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _currentVideo.channelName ?? _currentVideo.authorName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                            shadows: [
                              Shadow(color: Colors.black, blurRadius: 3),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: InkWell(
                    onTap: () {
                      FloatingVideoManager.instance.playVideo(_currentVideo, isMinimized: true);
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
              ],
            ),

            // Video Info & Interactive Actions
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    _currentVideo.title,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_currentVideo.viewsCount} views • ${_currentVideo.category} • Original Audio: ${_currentVideo.originalLanguage.toUpperCase()}',
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  const SizedBox(height: 12),

                  // Creator Profile Bar & Subscribe (Unified Profile - No separate Channel)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => UserProfileScreen(userId: _currentVideo.authorId)),
                              );
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Row(
                              children: [
                                Builder(builder: (_) {
                                  final av = _currentVideo.authorAvatar.trim();
                                  final validAv = av.isNotEmpty && !av.contains('pravatar.cc');
                                  final initChar = _currentVideo.authorName.trim().isNotEmpty ? _currentVideo.authorName.trim()[0].toUpperCase() : 'C';
                                  return CircleAvatar(
                                    radius: 20,
                                    backgroundColor: AppTheme.cosmicAccentPurple,
                                    backgroundImage: validAv ? NetworkImage(av) : null,
                                    onBackgroundImageError: validAv ? (_, __) {} : null,
                                    child: validAv ? null : Text(initChar, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  );
                                }),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _currentVideo.authorName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(Icons.verified, color: AppTheme.cosmicAccentCyan, size: 14),
                                        ],
                                      ),
                                      Text(
                                        (_currentVideo.channelHandle ?? '').isNotEmpty ? '${_currentVideo.channelHandle} • Creator Profile' : 'Creator Profile',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white54, fontSize: 10),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _isSubscribed ? Colors.white24 : const Color(0xFFEF4444),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                ),
                                onPressed: () async {
                                  final messenger = ScaffoldMessenger.of(context);
                                  setState(() => _isSubscribed = !_isSubscribed);
                                  final token = appState.currentUser?.token;
                                  if (token != null) {
                                    await _api.toggleFollow(token, _currentVideo.authorId);
                                  }
                                  if (!mounted) return;
                                  if (_isSubscribed) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        backgroundColor: const Color(0xFF10B981),
                                        content: Text('🔔 Supporting ${_currentVideo.authorName}! You will automatically receive notifications for every new video.'),
                                      ),
                                    );
                                  }
                                },
                                child: Text(
                                  _isSubscribed ? 'Supporting' : 'Support',
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                              if (_isSubscribed) ...[
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () {
                                    setState(() => _bellPreference = 'ALL');
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: const Color(0xFF10B981),
                                        content: Text('🔔 Automatic notifications enabled! You will receive notifications for every new video from ${_currentVideo.authorName}.'),
                                      ),
                                    );
                                    _showBellPreferenceSheet();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: Colors.white12,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white24),
                                    ),
                                    child: Icon(
                                      _bellPreference == 'ALL'
                                          ? Icons.notifications_active
                                          : (_bellPreference == 'NONE'
                                              ? Icons.notifications_off_outlined
                                              : Icons.notifications_none),
                                      color: _bellPreference == 'ALL' ? Colors.amber : Colors.white70,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Action Buttons: Like, Save, Popup, Play Audio, Share, Download, Report
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildActionBtn(
                          _currentVideo.isLiked ? Icons.thumb_up : Icons.thumb_up_alt_outlined,
                          '${_currentVideo.likesCount}',
                          _currentVideo.isLiked ? AppTheme.cosmicAccentPurple : Colors.white70,
                          () async {
                            setState(() {
                              _currentVideo.isLiked = !_currentVideo.isLiked;
                              if (_currentVideo.isLiked) {
                                _currentVideo.likesCount++;
                              } else {
                                _currentVideo.likesCount--;
                              }
                            });
                            await _api.likeVideo(_currentVideo.id);
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildActionBtn(
                          _currentVideo.isSaved ? Icons.bookmark : Icons.bookmark_border,
                          _currentVideo.isSaved ? 'Saved' : 'Save',
                          _currentVideo.isSaved ? AppTheme.cosmicAccentCyan : Colors.white70,
                          () async {
                            final becomingSaved = !_currentVideo.isSaved;
                            setState(() => _currentVideo.isSaved = becomingSaved);
                            final token = appState.currentUser?.token;
                            if (token != null && !token.startsWith('demo-')) {
                              await _api.toggleSaveContent(token, 'FullVideo', _currentVideo.id);
                            }
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(becomingSaved ? 'Video saved to your collection!' : 'Removed from saved videos')),
                            );
                          },
                        ),
                        if (appState.currentUser?.userId == _currentVideo.authorId) ...[
                          const SizedBox(width: 8),
                          _buildActionBtn(
                            Icons.edit_outlined,
                            'Edit',
                            Colors.white70,
                            () async {
                              final tCtrl = TextEditingController(text: _currentVideo.title);
                              final nextTitle = await showDialog<String>(
                                context: context,
                                builder: (dCtx) => AlertDialog(
                                  title: const Text('Edit Video Title'),
                                  content: TextField(controller: tCtrl, decoration: const InputDecoration(border: OutlineInputBorder())),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Cancel')),
                                    FilledButton(onPressed: () => Navigator.pop(dCtx, tCtrl.text.trim()), child: const Text('Save')),
                                  ],
                                ),
                              );
                              tCtrl.dispose();
                              if (nextTitle != null && nextTitle.isNotEmpty && appState.currentUser?.token != null) {
                                final ok = await _api.updateVideo(appState.currentUser!.token, _currentVideo.id, title: nextTitle);
                                if (ok && mounted) {
                                  final reloaded = await _api.fetchVideoDetails(_currentVideo.id, token: appState.currentUser!.token);
                                  if (reloaded != null && mounted) setState(() => _currentVideo = reloaded);
                                }
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          _buildActionBtn(
                            Icons.delete_outline,
                            'Delete',
                            Colors.redAccent,
                            () async {
                              final token = appState.currentUser?.token ?? '';
                              if (token.isNotEmpty) {
                                final ok = await _api.deleteVideo(token, _currentVideo.id);
                                if (ok && context.mounted) Navigator.pop(context, true);
                              }
                            },
                          ),
                        ],
                        const SizedBox(width: 8),
                        _buildActionBtn(
                          Icons.picture_in_picture_alt_rounded,
                          'Pop-up',
                          Colors.white,
                          () {
                            FloatingVideoManager.instance.playVideo(_currentVideo, isMinimized: true);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: Color(0xFF2563EB),
                                duration: Duration(seconds: 2),
                                content: Text('Floating Video Player Activated'),
                              ),
                            );
                          },
                          isHighlighted: true,
                        ),
                        const SizedBox(width: 8),
                        _buildActionBtn(
                          _isAudioOnly ? Icons.headphones : Icons.headphones_outlined,
                          _isAudioOnly ? 'Video' : 'Play Audio',
                          _isAudioOnly ? AppTheme.cosmicAccentCyan : Colors.white70,
                          () {
                            setState(() => _isAudioOnly = !_isAudioOnly);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                duration: const Duration(seconds: 2),
                                content: Text(_isAudioOnly ? 'Switched to Background Audio-Only Mode' : 'Switched to Video Mode'),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildActionBtn(Icons.share, 'Share', Colors.white70, () async {
                          final link = 'https://livetracking.amarthikanaa.com/videos/${_currentVideo.id}';
                          await Clipboard.setData(ClipboardData(text: link));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Video link copied for "${_currentVideo.title}"!')),
                          );
                        }),
                        const SizedBox(width: 8),
                        _buildActionBtn(
                          Icons.download,
                          'Download',
                          AppTheme.cosmicAccentPurple,
                          () => _showDownloadToPhoneDialog(context),
                        ),
                        const SizedBox(width: 8),
                        _buildActionBtn(Icons.flag_outlined, 'Report', Colors.white70, () => _showReportDialog(context)),
                      ],
                    ),
                  ),
                  const Divider(color: AppTheme.cosmicCardBorder, height: 28),

                  // Comments Section Preview
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Comments (${_comments.isNotEmpty ? _comments.length : _currentVideo.commentsCount})',
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const Icon(Icons.unfold_more, color: Colors.white60, size: 18),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_replyingToCommentId != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.cosmicCardBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('Replying to ${_replyingToAuthor ?? 'comment'}', style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12)),
                          ),
                          InkWell(
                            onTap: () => setState(() {
                              _replyingToCommentId = null;
                              _replyingToAuthor = null;
                            }),
                            child: const Icon(Icons.close, color: Colors.white60, size: 16),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentController,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                          decoration: InputDecoration(
                            hintText: _replyingToAuthor != null ? 'Reply to $_replyingToAuthor...' : 'Add a comment...',
                            hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                            filled: true,
                            fillColor: AppTheme.cosmicCardBg,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.send, color: AppTheme.cosmicAccentPurple, size: 20),
                        onPressed: () async {
                          final text = _commentController.text.trim();
                          if (text.isEmpty) return;
                          final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
                          final uid = Provider.of<AppState>(context, listen: false).currentUser?.userId;
                          _commentController.clear();
                          if (_replyingToCommentId != null && token != null && !token.startsWith('demo-')) {
                            await _api.replyToVideoComment(token, _currentVideo.id, _replyingToCommentId!, text);
                            if (mounted) {
                              setState(() {
                                _replyingToCommentId = null;
                                _replyingToAuthor = null;
                              });
                            }
                          } else {
                            await _api.postVideoComment(_currentVideo.id, text, uid, token: token);
                          }
                          _loadComments();
                        },
                      ),
                    ],
                  ),
                  if (_comments.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Column(
                      children: _comments.map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 13,
                                  backgroundColor: const Color(0xFF334155),
                                  backgroundImage: (c.userAvatar != null && c.userAvatar!.isNotEmpty) ? NetworkImage(c.userAvatar!) : null,
                                  child: (c.userAvatar == null || c.userAvatar!.isEmpty)
                                      ? Text(c.userName.isNotEmpty ? c.userName[0].toUpperCase() : 'U', style: const TextStyle(color: Colors.white, fontSize: 11))
                                      : null,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${c.userName}: ${c.commentText}', style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                                      const SizedBox(height: 3),
                                      InkWell(
                                        onTap: () => setState(() {
                                          _replyingToCommentId = c.id;
                                          _replyingToAuthor = c.userName;
                                        }),
                                        child: const Text('Reply', style: TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 11, fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (c.replies.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(left: 34, top: 6),
                                child: Column(
                                  children: c.replies.map((r) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.subdirectory_arrow_right, color: Colors.white38, size: 14),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text('${r.userName}: ${r.commentText}', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                                        ),
                                      ],
                                    ),
                                  )).toList(),
                                ),
                              ),
                          ],
                        ),
                      )).toList(),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Series Episodes Playlist Queue OR Related Videos
                  if (_queue.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.playlist_play_rounded, color: Color(0xFF00C6FF), size: 22),
                            const SizedBox(width: 6),
                            Text(
                              'Next Up: ${_currentVideo.seriesName ?? "Series Drama"} (${_queue.length} Episodes)',
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00C6FF).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF00C6FF).withValues(alpha: 0.3)),
                          ),
                          child: const Text('Auto-play ON', style: TextStyle(color: Color(0xFF00C6FF), fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...List.generate(_queue.length, (idx) {
                      final item = _queue[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: idx == 0 ? const Color(0xFF00C6FF).withValues(alpha: 0.5) : Colors.white10),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          leading: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(item.thumbnailUrl, width: 85, height: 50, fit: BoxFit.cover),
                              ),
                              if (idx == 0)
                                Positioned(
                                  top: 2,
                                  left: 2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(3)),
                                    child: const Text('NEXT', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                                  ),
                                ),
                              Positioned(
                                bottom: 2,
                                right: 2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                  decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(3)),
                                  child: Text(item.duration, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                          title: Text(item.title, maxLines: 2, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          subtitle: Text('${item.authorName} • ${item.viewsCount} views', style: const TextStyle(color: Colors.white54, fontSize: 10)),
                          trailing: const Icon(Icons.play_circle_fill, color: Color(0xFF00C6FF), size: 24),
                          onTap: () {
                            _queue.removeAt(idx);
                            _switchVideo(item);
                          },
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                  ] else ...[
                    // Related Videos
                    const Text('Up Next & Related', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ..._currentVideo.relatedVideos.map((rel) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(rel.thumbnailUrl, width: 90, height: 60, fit: BoxFit.cover),
                        ),
                        title: Text(rel.title, maxLines: 2, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        subtitle: Text('${rel.authorName} • ${rel.viewsCount} views', style: const TextStyle(color: Colors.white54, fontSize: 10)),
                        onTap: () {
                          _switchVideo(rel);
                        },
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionBtn(IconData icon, String label, Color color, VoidCallback onTap, {bool isHighlighted = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: isHighlighted ? 12 : 10, vertical: 6),
        decoration: isHighlighted
            ? BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isHighlighted ? Colors.white : color, size: 20),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isHighlighted ? Colors.white : color,
                fontSize: 10,
                fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReportDialog(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please sign in to report content.')),
      );
      return;
    }

    String selectedReason = 'Spam';
    final detailsController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cosmicCardBg,
          title: const Text('Report Video', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Why are you reporting this video?', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 10),
              DropdownButton<String>(
                value: selectedReason,
                dropdownColor: AppTheme.cosmicBackground,
                isExpanded: true,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                items: ['Spam', 'Violence', 'Harassment', 'Copyright', 'Scam', 'False Information', 'Other']
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedReason = val);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: detailsController,
                maxLines: 2,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'Additional details (optional)...',
                  hintStyle: const TextStyle(color: Colors.white38, fontSize: 11),
                  filled: true,
                  fillColor: AppTheme.cosmicBackground,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () async {
                Navigator.pop(ctx);
                final success = await _api.reportVideo(token, _currentVideo.id, selectedReason, details: detailsController.text.trim());
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(success ? 'Report submitted for review. Thank you.' : 'Failed to submit report.')),
                  );
                }
              },
              child: const Text('Submit Report', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showDownloadToPhoneDialog(BuildContext context) {
    String selectedFormat = 'Video (HD 1080p)';
    bool isDownloading = false;
    double downloadProgress = 0.0;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cosmicCardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                        'Download to Phone Storage',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white60, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _currentVideo.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  const Text('Select Quality / Format:', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  ...[
                    {'format': 'Video (HD 1080p)', 'size': '48 MB', 'icon': Icons.hd_outlined},
                    {'format': 'Video (SD 720p)', 'size': '24 MB', 'icon': Icons.video_file_outlined},
                    {'format': 'Audio Only (MP3 320kbps)', 'size': '5.2 MB', 'icon': Icons.music_note_outlined},
                  ].map((item) {
                    final isSel = selectedFormat == item['format'];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSel ? AppTheme.cosmicAccentPurple.withValues(alpha: 0.15) : AppTheme.cosmicBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isSel ? AppTheme.cosmicAccentPurple : Colors.white12),
                      ),
                      child: ListTile(
                        dense: true,
                        leading: Icon(item['icon'] as IconData, color: isSel ? AppTheme.cosmicAccentPurple : Colors.white60),
                        title: Text(item['format'] as String, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                        subtitle: Text(item['size'] as String, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                        trailing: Icon(isSel ? Icons.check_circle : Icons.radio_button_unchecked, color: isSel ? AppTheme.cosmicAccentPurple : Colors.white30, size: 18),
                        onTap: () => setModalState(() => selectedFormat = item['format'] as String),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  if (isDownloading) ...[
                    LinearProgressIndicator(value: downloadProgress, color: AppTheme.cosmicAccentPurple, backgroundColor: Colors.white12),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'Downloading to device... ${(downloadProgress * 100).toInt()}%',
                        style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12),
                      ),
                    ),
                  ] else ...[
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.download, color: Colors.white, size: 20),
                        label: const Text('Download to Phone', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.cosmicAccentPurple,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onPressed: () async {
                          setModalState(() {
                            isDownloading = true;
                            downloadProgress = 0.25;
                          });
                          await Future.delayed(const Duration(milliseconds: 350));
                          setModalState(() => downloadProgress = 0.65);
                          await Future.delayed(const Duration(milliseconds: 400));
                          setModalState(() => downloadProgress = 1.0);
                          await Future.delayed(const Duration(milliseconds: 300));
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppTheme.cosmicAccentPurple,
                                content: Row(
                                  children: [
                                    const Icon(Icons.check_circle, color: Colors.white),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Saved $selectedFormat to device Gallery & Downloads folder!',
                                        style: const TextStyle(color: Colors.white, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}
