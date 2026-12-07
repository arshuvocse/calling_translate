import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api_client.dart';
import '../app_state.dart';

class StoryViewerScreen extends StatefulWidget {
  final String? storyId;
  final String authorName;
  final String authorAvatar;
  final List<String> storyImages;
  final String? caption;
  final String? musicTitle;
  final String? musicArtist;

  const StoryViewerScreen({
    super.key,
    this.storyId,
    this.authorName = 'Ahmad Hossain',
    this.authorAvatar = 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=150&q=80',
    this.storyImages = const [
      'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
      'https://images.unsplash.com/photo-1519046904884-53103b34b206?auto=format&fit=crop&w=800&q=80',
      'https://images.unsplash.com/photo-1476514525535-07fb3b4ae5f1?auto=format&fit=crop&w=800&q=80',
    ],
    this.caption,
    this.musicTitle,
    this.musicArtist,
  });

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  double _percent = 0.0;
  Timer? _timer;
  bool _isPaused = false;
  final Set<int> _likedStoryIndices = <int>{};
  final TextEditingController _replyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _startStoryTimer();
    if (widget.storyId != null && widget.storyId!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        String? token;
        try {
          token = Provider.of<AppState>(context, listen: false).currentUser?.token;
        } catch (_) {}
        ApiClient().viewStory(widget.storyId!, token: token);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _replyController.dispose();
    super.dispose();
  }

  void _startStoryTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!_isPaused && mounted) {
        setState(() {
          _percent += 0.01;
          if (_percent >= 1.0) {
            _percent = 0.0;
            if (_currentIndex < widget.storyImages.length - 1) {
              _currentIndex++;
            } else {
              _timer?.cancel();
              Navigator.pop(context);
            }
          }
        });
      }
    });
  }

  void _previousStory() {
    setState(() {
      _percent = 0.0;
      if (_currentIndex > 0) {
        _currentIndex--;
      }
    });
  }

  void _nextStory() {
    setState(() {
      _percent = 0.0;
      if (_currentIndex < widget.storyImages.length - 1) {
        _currentIndex++;
      } else {
        _timer?.cancel();
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.storyImages.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          title: Text(widget.authorName),
        ),
        body: Center(
          child: Text(
            widget.caption?.isNotEmpty == true ? widget.caption! : 'No story media available.',
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ),
      );
    }
    final safeIdx = _currentIndex.clamp(0, widget.storyImages.length - 1);
    final currentImage = widget.storyImages[safeIdx];

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapDown: (_) => setState(() => _isPaused = true),
        onTapUp: (_) => setState(() => _isPaused = false),
        onTapCancel: () => setState(() => _isPaused = false),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background Story Image
            Image.network(
              currentImage,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: Colors.black),
            ),

            // Subtle Gradient Shadow at Top and Bottom
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.6),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.4, 0.85],
                  ),
                ),
              ),
            ),

            // Left & Right Tap Navigators
            Positioned(
              left: 0,
              top: 100,
              bottom: 100,
              width: MediaQuery.of(context).size.width * 0.35,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _previousStory,
              ),
            ),
            Positioned(
              right: 0,
              top: 100,
              bottom: 100,
              width: MediaQuery.of(context).size.width * 0.35,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _nextStory,
              ),
            ),

            // Top Segmented Progress Bar & Creator Bar
            SafeArea(
              child: Column(
                children: [
                  // Segmented Indicators
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: List.generate(widget.storyImages.length, (index) {
                        double val = 0.0;
                        if (index < _currentIndex) {
                          val = 1.0;
                        } else if (index == _currentIndex) {
                          val = _percent;
                        }
                        return Expanded(
                          child: Container(
                            height: 3,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: val.clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  // Creator Header Bar (Screen #7)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundImage: NetworkImage(widget.authorAvatar),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.authorName,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                            const Text('2h ago', style: TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white, size: 24),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),

                  // Optional Attached Song Banner (Facebook / Instagram Style)
                  if (widget.musicTitle != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24, width: 0.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.music_note_rounded, color: Color(0xFF6366F1), size: 16),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${widget.musicTitle!} • ${widget.musicArtist ?? "Music"}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('Playing 🎵', style: TextStyle(color: Color(0xFF10B981), fontSize: 9, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Bottom Reply Bar matching Screen #7
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _replyController,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Send message...',
                          hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
                          filled: true,
                          fillColor: Colors.black54,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: Colors.white24)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        onSubmitted: (val) async {
                          final msg = val.trim();
                          if (msg.isNotEmpty) {
                            final messenger = ScaffoldMessenger.of(context);
                            final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                            bool ok = true;
                            if (widget.storyId != null && widget.storyId!.isNotEmpty &&
                                token.isNotEmpty && !token.startsWith('demo-')) {
                              final res = await ApiClient().replyStory(token, widget.storyId!, msg);
                              ok = res != null;
                            }
                            if (ok) _replyController.clear();
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  backgroundColor: ok ? null : Colors.redAccent,
                                  content: Text(ok ? 'Reply sent!' : 'Failed to send story reply.'),
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          _likedStoryIndices.contains(_currentIndex)
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: _likedStoryIndices.contains(_currentIndex)
                              ? Colors.redAccent
                              : Colors.white,
                          size: 24,
                        ),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                          final nowLiked = !_likedStoryIndices.contains(_currentIndex);
                          setState(() {
                            if (nowLiked) {
                              _likedStoryIndices.add(_currentIndex);
                            } else {
                              _likedStoryIndices.remove(_currentIndex);
                            }
                          });
                          bool ok = true;
                          if (widget.storyId != null && widget.storyId!.isNotEmpty &&
                              token.isNotEmpty && !token.startsWith('demo-')) {
                            final res = await ApiClient().toggleStoryLike(token, widget.storyId!);
                            ok = res != null;
                          }
                          if (!mounted) return;
                          if (!ok) {
                            setState(() {
                              if (nowLiked) {
                                _likedStoryIndices.remove(_currentIndex);
                              } else {
                                _likedStoryIndices.add(_currentIndex);
                              }
                            });
                            messenger.showSnackBar(
                              const SnackBar(
                                backgroundColor: Colors.redAccent,
                                content: Text('Failed to update story reaction.'),
                              ),
                            );
                            return;
                          }
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(nowLiked ? 'Liked story! ❤️' : 'Story like removed'),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.send_rounded, color: Colors.white, size: 22),
                        onPressed: () async {
                          final msg = _replyController.text.trim();
                          if (msg.isNotEmpty) {
                            final messenger = ScaffoldMessenger.of(context);
                            final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                            bool ok = true;
                            if (widget.storyId != null && widget.storyId!.isNotEmpty &&
                                token.isNotEmpty && !token.startsWith('demo-')) {
                              final res = await ApiClient().replyStory(token, widget.storyId!, msg);
                              ok = res != null;
                            }
                            if (ok) _replyController.clear();
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  backgroundColor: ok ? null : Colors.redAccent,
                                  content: Text(ok ? 'Reply sent!' : 'Failed to send story reply.'),
                                ),
                              );
                            }
                          }
                        },
                      ),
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
}
