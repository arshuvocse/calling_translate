import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../config.dart';

/// Real video playback widget backed by `video_player`, with safe thumbnail fallback
/// when no valid video stream URL is provided or platform channels are unavailable (e.g. widget tests).
class RealVideoPlayerSurface extends StatefulWidget {
  final String videoUrl;
  final String thumbnailUrl;
  final bool isPlaying;
  final double playbackSpeed;
  final Duration? seekTarget;
  final void Function(Duration position, Duration duration, bool initialized)? onProgress;

  const RealVideoPlayerSurface({
    super.key,
    required this.videoUrl,
    required this.thumbnailUrl,
    this.isPlaying = false,
    this.playbackSpeed = 1.0,
    this.seekTarget,
    this.onProgress,
  });

  @override
  State<RealVideoPlayerSurface> createState() => _RealVideoPlayerSurfaceState();
}

class _RealVideoPlayerSurfaceState extends State<RealVideoPlayerSurface> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _hasError = false;
  bool _autoplayBlocked = false;
  bool _isMutedAutoplay = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  @override
  void didUpdateWidget(covariant RealVideoPlayerSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposeController();
      _initController();
      return;
    }
    final ctrl = _controller;
    if (ctrl != null && _initialized) {
      if (oldWidget.isPlaying != widget.isPlaying) {
        if (widget.isPlaying) {
          unawaited(_safePlay(ctrl));
        } else {
          unawaited(ctrl.pause().catchError((_) {}));
        }
      }
      if (oldWidget.playbackSpeed != widget.playbackSpeed) {
        unawaited(ctrl.setPlaybackSpeed(widget.playbackSpeed).catchError((_) {}));
      }
      if (widget.seekTarget != null && widget.seekTarget != oldWidget.seekTarget) {
        unawaited(ctrl.seekTo(widget.seekTarget!).catchError((_) {}));
      }
    }
  }

  Uri? _resolveMediaUri(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = Uri.tryParse(trimmed);
    if (parsed != null && parsed.hasScheme) {
      if (parsed.isScheme('http') || parsed.isScheme('https')) {
        return parsed;
      }
      return null;
    }
    if (trimmed.startsWith('//')) {
      return Uri.tryParse('https:$trimmed');
    }
    return AppConfig.api(trimmed);
  }

  Future<void> _safePlay(
    VideoPlayerController ctrl, {
    bool fromUserGesture = false,
  }) async {
    if (!mounted || _controller != ctrl) return;
    try {
      if (fromUserGesture && _isMutedAutoplay) {
        await ctrl.setVolume(1.0);
        if (mounted) {
          setState(() => _isMutedAutoplay = false);
        }
      }
      await ctrl.play();
      if (mounted && _autoplayBlocked) {
        setState(() => _autoplayBlocked = false);
      }
    } catch (_) {
      // Browser autoplay policies block unmuted playback without a user gesture.
      // Retry muted once on Web so video renders cleanly without throwing.
      if (kIsWeb && !fromUserGesture) {
        try {
          await ctrl.setVolume(0.0);
          await ctrl.play();
          if (mounted && _controller == ctrl) {
            setState(() {
              _isMutedAutoplay = true;
              _autoplayBlocked = false;
            });
          }
          return;
        } catch (_) {}
      }
      if (mounted && _controller == ctrl) {
        setState(() {
          _autoplayBlocked = true;
        });
      }
    }
  }

  Future<void> _initController() async {
    final uri = _resolveMediaUri(widget.videoUrl);
    if (uri == null) {
      return;
    }

    final ctrl = VideoPlayerController.networkUrl(uri);
    _controller = ctrl;
    ctrl.addListener(_onTick);
    try {
      await ctrl.initialize();
      if (!mounted || _controller != ctrl) {
        ctrl.removeListener(_onTick);
        unawaited(ctrl.dispose().catchError((_) {}));
        return;
      }
      setState(() {
        _initialized = true;
        _hasError = false;
        _autoplayBlocked = false;
        _isMutedAutoplay = false;
      });
      try {
        await ctrl.setPlaybackSpeed(widget.playbackSpeed);
      } catch (_) {}
      if (widget.seekTarget != null) {
        try {
          await ctrl.seekTo(widget.seekTarget!);
        } catch (_) {}
      }
      if (widget.isPlaying) {
        await _safePlay(ctrl);
      }
      widget.onProgress?.call(ctrl.value.position, ctrl.value.duration, true);
    } catch (_) {
      if (_controller == ctrl) {
        _controller = null;
      }
      ctrl.removeListener(_onTick);
      unawaited(ctrl.dispose().catchError((_) {}));
      if (mounted) {
        setState(() {
          _initialized = false;
          _hasError = true;
        });
      }
    }
  }

  void _onTick() {
    final ctrl = _controller;
    if (ctrl == null || !mounted) return;
    widget.onProgress?.call(ctrl.value.position, ctrl.value.duration, _initialized);
  }

  void _disposeController() {
    final ctrl = _controller;
    _controller = null;
    _initialized = false;
    _autoplayBlocked = false;
    _isMutedAutoplay = false;
    if (ctrl != null) {
      ctrl.removeListener(_onTick);
      unawaited(ctrl.dispose().catchError((_) {}));
    }
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    if (_initialized && ctrl != null && !_hasError) {
      final videoSurface = FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: ctrl.value.size.width > 0 ? ctrl.value.size.width : 16,
          height: ctrl.value.size.height > 0 ? ctrl.value.size.height : 9,
          child: VideoPlayer(ctrl),
        ),
      );
      if (!_autoplayBlocked && !_isMutedAutoplay) {
        return videoSurface;
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          videoSurface,
          if (_autoplayBlocked)
            Center(
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Tap to play',
                  iconSize: 44,
                  color: Colors.white,
                  icon: const Icon(Icons.play_arrow_rounded),
                  onPressed: () => unawaited(_safePlay(ctrl, fromUserGesture: true)),
                ),
              ),
            )
          else if (_isMutedAutoplay)
            Positioned(
              right: 8,
              bottom: 8,
              child: Material(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => unawaited(_safePlay(ctrl, fromUserGesture: true)),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.volume_off_rounded, color: Colors.white, size: 16),
                        SizedBox(width: 4),
                        Text(
                          'Tap to unmute',
                          style: TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    final resolvedThumb = _resolveMediaUri(widget.thumbnailUrl)?.toString();
    if (resolvedThumb != null && resolvedThumb.isNotEmpty) {
      return Image.network(
        resolvedThumb,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1E293B)),
      );
    }

    return Container(
      color: const Color(0xFF0F172A),
      child: const Center(
        child: Icon(Icons.play_circle_outline_rounded, color: Colors.white38, size: 48),
      ),
    );
  }
}
