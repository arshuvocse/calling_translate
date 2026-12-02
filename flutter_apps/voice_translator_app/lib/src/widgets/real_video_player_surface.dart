import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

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
          ctrl.play();
        } else {
          ctrl.pause();
        }
      }
      if (oldWidget.playbackSpeed != widget.playbackSpeed) {
        ctrl.setPlaybackSpeed(widget.playbackSpeed);
      }
      if (widget.seekTarget != null && widget.seekTarget != oldWidget.seekTarget) {
        ctrl.seekTo(widget.seekTarget!);
      }
    }
  }

  Future<void> _initController() async {
    final rawUrl = widget.videoUrl.trim();
    final uri = Uri.tryParse(rawUrl);
    if (rawUrl.isEmpty || uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
      return;
    }

    try {
      final ctrl = VideoPlayerController.networkUrl(uri);
      _controller = ctrl;
      ctrl.addListener(_onTick);
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _initialized = true;
        _hasError = false;
      });
      await ctrl.setPlaybackSpeed(widget.playbackSpeed);
      if (widget.isPlaying) {
        await ctrl.play();
      }
      widget.onProgress?.call(ctrl.value.position, ctrl.value.duration, true);
    } catch (_) {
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
    if (ctrl != null) {
      ctrl.removeListener(_onTick);
      ctrl.dispose();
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
      return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: ctrl.value.size.width > 0 ? ctrl.value.size.width : 16,
          height: ctrl.value.size.height > 0 ? ctrl.value.size.height : 9,
          child: VideoPlayer(ctrl),
        ),
      );
    }

    if (widget.thumbnailUrl.trim().isNotEmpty) {
      return Image.network(
        widget.thumbnailUrl,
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
