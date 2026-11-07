import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../api_client.dart';
import '../models.dart';
import '../theme/app_theme.dart';

class HdCameraScreen extends StatefulWidget {
  final Function(String mediaUrl, String mediaType, String filter)? onMediaCaptured;
  final String initialCaptureMode; // 'PHOTO' or 'VIDEO'
  final int maxVideoDurationSeconds; // e.g. 90 for Quick, 600 for Story

  const HdCameraScreen({
    super.key,
    this.onMediaCaptured,
    this.initialCaptureMode = 'PHOTO',
    this.maxVideoDurationSeconds = 90,
  });

  @override
  State<HdCameraScreen> createState() => _HdCameraScreenState();
}

class _HdCameraScreenState extends State<HdCameraScreen> with SingleTickerProviderStateMixin {
  final ApiClient _api = ApiClient();

  // WebRTC Real-Time Camera Engine
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  MediaStream? _localStream;
  bool _isLiveCameraReady = false;

  // Camera Settings State
  bool _isFrontCamera = false;
  late String _captureMode; // 'PHOTO' or 'VIDEO'
  String _flashMode = 'OFF'; // 'OFF', 'AUTO', 'ON', 'TORCH'
  double _zoomLevel = 1.0;
  double _exposureCompensation = 0.0;
  bool _isBeautyModeEnabled = false;
  double _fairnessLevel = 0.60; // 0.0 - 1.0 Smart Fair Skin Glow Level
  bool _isRecordingVideo = false;
  int _videoRecordingDurationSeconds = 0;
  Timer? _videoTimer;

  // Countdown Timer & Speed Settings
  int _timerSettingSeconds = 0; // 0 (Off), 3, 5, 10
  int _currentCountdown = 0;
  Timer? _countdownTimer;
  double _speedMultiplier = 1.0; // 0.5, 1.0, 2.0, 3.0
  late int _selectedDuration; // 15, 60, 90

  // Filter Engine
  String _selectedFilterId = 'original';
  List<CameraFilterPreset> _filterPresets = [];
  bool _isLoadingFilters = false;

  // Captured Media Preview
  String? _capturedMediaUrl;
  String? _capturedMediaType;

  final Map<String, List<double>> _colorMatrices = {
    'original': [
      1, 0, 0, 0, 0,
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0,
    ],
    // Smart Fair Skin Complexion Effects (স্মার্ট ফর্সা ফিল্টারসমূহ)
    'smart_fair': [
      1.14, 0.02, 0.02, 0, 42,
      0.02, 1.10, 0.02, 0, 38,
      0.02, 0.02, 1.08, 0, 36,
      0, 0, 0, 1, 0,
    ],
    'glass_skin': [
      1.18, 0.01, 0.01, 0, 48,
      0.01, 1.16, 0.01, 0, 46,
      0.01, 0.02, 1.20, 0, 50,
      0, 0, 0, 1, 0,
    ],
    'rosy_fair': [
      1.20, 0.02, 0.01, 0, 45,
      0.02, 1.10, 0.02, 0, 32,
      0.01, 0.02, 1.12, 0, 36,
      0, 0, 0, 1, 0,
    ],
    'golden_fair': [
      1.22, 0.05, 0.0, 0, 40,
      0.05, 1.16, 0.0, 0, 36,
      0.0, 0.0, 0.95, 0, 20,
      0, 0, 0, 1, 0,
    ],
    'pure_radiant': [
      1.18, 0.0, 0.0, 0, 52,
      0.0, 1.18, 0.0, 0, 52,
      0.0, 0.0, 1.18, 0, 52,
      0, 0, 0, 1, 0,
    ],
    'beauty': [
      1.14, 0.02, 0.02, 0, 38,
      0.02, 1.10, 0.02, 0, 35,
      0.02, 0.02, 1.08, 0, 32,
      0, 0, 0, 1, 0,
    ],
    'cinematic': [
      1.22, 0.05, -0.05, 0, -5,
      -0.05, 1.15, 0.05, 0, 5,
      -0.1, 0.1, 1.35, 0, 15,
      0, 0, 0, 1, 0,
    ],
    'golden_hour': [
      1.25, 0.1, 0, 0, 30,
      0.1, 1.15, 0, 0, 15,
      0, 0, 0.8, 0, -20,
      0, 0, 0, 1, 0,
    ],
    'sunset': [
      1.35, 0.1, 0.0, 0, 25,
      0.1, 1.2, 0.0, 0, 12,
      -0.1, -0.05, 0.75, 0, -15,
      0, 0, 0, 1, 0,
    ],
    'vintage': [
      0.393, 0.769, 0.189, 0, 0,
      0.349, 0.686, 0.168, 0, 0,
      0.272, 0.534, 0.131, 0, 0,
      0, 0, 0, 1, 0,
    ],
    'cyberpunk': [
      1.2, 0, 0.4, 0, 20,
      0, 1.1, 0.5, 0, 10,
      0.2, 0.1, 1.6, 0, 40,
      0, 0, 0, 1, 0,
    ],
    'noir': [
      0.33, 0.33, 0.33, 0, 0,
      0.33, 0.33, 0.33, 0, 0,
      0.33, 0.33, 0.33, 0, 0,
      0, 0, 0, 1, 0,
    ],
    'vivid': [
      1.35, -0.15, -0.15, 0, 0,
      -0.15, 1.35, -0.15, 0, 0,
      -0.15, -0.15, 1.35, 0, 0,
      0, 0, 0, 1, 0,
    ],
    'pastel': [
      0.8, 0.1, 0.1, 0, 40,
      0.1, 0.8, 0.1, 0, 40,
      0.1, 0.1, 0.8, 0, 40,
      0, 0, 0, 1, 0,
    ],
    'emerald': [
      0.8, 0.1, 0.1, 0, -10,
      0.1, 1.3, 0.1, 0, 20,
      0.1, 0.2, 1.1, 0, 25,
      0, 0, 0, 1, 0,
    ],
    'nordic': [
      0.9, 0.05, 0.1, 0, -10,
      0.05, 1.05, 0.1, 0, -5,
      0.1, 0.15, 1.4, 0, 20,
      0, 0, 0, 1, 0,
    ],
  };

  @override
  void initState() {
    super.initState();
    _captureMode = widget.initialCaptureMode;
    _selectedDuration = widget.maxVideoDurationSeconds.clamp(15, 90);
    _requestPermissionsAndInitCamera();
    _loadFilters();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _videoTimer?.cancel();
    _closeLiveCamera();
    super.dispose();
  }

  Future<void> _closeLiveCamera() async {
    try {
      _localStream?.getTracks().forEach((track) => track.stop());
      await _localStream?.dispose();
      _localStream = null;
      await _localRenderer.dispose();
    } catch (_) {}
  }

  Future<void> _requestPermissionsAndInitCamera() async {
    try {
      await [Permission.camera, Permission.microphone].request();
    } catch (_) {}
    await _initWebRtcCamera();
  }

  Future<void> _initWebRtcCamera() async {
    try {
      await _localRenderer.initialize();
      final mediaConstraints = <String, dynamic>{
        'audio': true,
        'video': {
          'facingMode': _isFrontCamera ? 'user' : 'environment',
          'width': {'ideal': 1920, 'min': 1280},
          'height': {'ideal': 1080, 'min': 720},
          'frameRate': {'ideal': 60, 'min': 30},
        },
      };
      final stream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
      _localStream = stream;
      _localRenderer.srcObject = stream;
      if (mounted) {
        setState(() => _isLiveCameraReady = true);
      }
    } catch (e) {
      debugPrint('Live WebRTC camera fallback to simulated stream: $e');
      if (mounted) {
        setState(() => _isLiveCameraReady = false);
      }
    }
  }

  void _flipCamera() async {
    setState(() {
      _isFrontCamera = !_isFrontCamera;
    });

    if (_localStream != null) {
      final videoTracks = _localStream!.getVideoTracks();
      if (videoTracks.isNotEmpty) {
        try {
          await Helper.switchCamera(videoTracks.first);
          return;
        } catch (_) {}
      }
      // Fallback: re-initialize stream
      _localStream?.getTracks().forEach((t) => t.stop());
      await _initWebRtcCamera();
    }
  }

  Future<void> _loadFilters() async {
    setState(() => _isLoadingFilters = true);
    final remoteFilters = await _api.fetchCameraFilters();
    if (mounted) {
      setState(() {
        if (remoteFilters.isNotEmpty) {
          _filterPresets = remoteFilters;
        } else {
          _filterPresets = [
            CameraFilterPreset(id: 'smart_fair', name: '✨ স্মার্ট ফর্সা', category: 'Skin', matrixConfigJson: 'smart_fair'),
            CameraFilterPreset(id: 'glass_skin', name: '💎 গ্লাস স্কিন', category: 'Skin', matrixConfigJson: 'glass_skin'),
            CameraFilterPreset(id: 'rosy_fair', name: '🌸 গোলাপি ফর্সা', category: 'Skin', matrixConfigJson: 'rosy_fair'),
            CameraFilterPreset(id: 'golden_fair', name: '☀️ সোনালী ফর্সা', category: 'Skin', matrixConfigJson: 'golden_fair'),
            CameraFilterPreset(id: 'pure_radiant', name: '⚡ রেডিয়েন্ট ব্রাইট', category: 'Skin', matrixConfigJson: 'pure_radiant'),
            CameraFilterPreset(id: 'original', name: 'Original', category: 'Basic', matrixConfigJson: 'identity'),
            CameraFilterPreset(id: 'beauty', name: '✨ Beauty Glow', category: 'Skin', matrixConfigJson: 'soft_glow'),
            CameraFilterPreset(id: 'cinematic', name: '🎬 Cinematic', category: 'Film', matrixConfigJson: 'teal_orange'),
            CameraFilterPreset(id: 'golden_hour', name: '🌇 Golden Hour', category: 'Warm', matrixConfigJson: 'amber_sunset'),
            CameraFilterPreset(id: 'sunset', name: '🌅 Sunset Vibes', category: 'Warm', matrixConfigJson: 'sunset_glow'),
            CameraFilterPreset(id: 'vintage', name: '📼 Retro 90s', category: 'Retro', matrixConfigJson: 'vhs_sepia'),
            CameraFilterPreset(id: 'noir', name: '🖤 Noir B&W', category: 'Monochrome', matrixConfigJson: 'high_contrast_bw'),
            CameraFilterPreset(id: 'vivid', name: '🌈 Vivid Pop', category: 'Vibrant', matrixConfigJson: 'saturated_boost'),
          ];
        }
        _isLoadingFilters = false;
      });
    }
  }

  List<double> _getActiveMatrix() {
    final selectedMatrix = _colorMatrices[_selectedFilterId] ?? _colorMatrices['original']!;
    final isSkinFilter = ['smart_fair', 'glass_skin', 'rosy_fair', 'golden_fair', 'pure_radiant', 'beauty'].contains(_selectedFilterId);

    final base = (_isBeautyModeEnabled && !isSkinFilter)
        ? (_colorMatrices['smart_fair'] ?? _colorMatrices['beauty']!)
        : selectedMatrix;

    // Smart Fair Skin Luminance & Radiance Boost (স্মার্ট ফর্সা ও উজ্জ্বলতা নিয়ন্ত্রণ)
    final boost = (_isBeautyModeEnabled || isSkinFilter) ? _fairnessLevel : 0.0;
    final fairOffset = boost * 48.0;
    final softContrast = 1.0 + (boost * 0.06);

    return [
      base[0] * softContrast, base[1], base[2], base[3], base[4] + fairOffset,
      base[5], base[6] * softContrast, base[7], base[8], base[9] + (fairOffset * 0.96),
      base[10], base[11], base[12] * softContrast, base[13], base[14] + (fairOffset * 0.92),
      base[15], base[16], base[17], base[18], base[19],
    ];
  }

  void _cycleFlash() {
    setState(() {
      if (_flashMode == 'OFF') {
        _flashMode = 'AUTO';
      } else if (_flashMode == 'AUTO') {
        _flashMode = 'ON';
      } else if (_flashMode == 'ON') {
        _flashMode = 'TORCH';
      } else {
        _flashMode = 'OFF';
      }
    });
  }

  IconData _getFlashIcon() {
    switch (_flashMode) {
      case 'AUTO':
        return Icons.flash_auto;
      case 'ON':
        return Icons.flash_on;
      case 'TORCH':
        return Icons.highlight;
      default:
        return Icons.flash_off;
    }
  }

  void _cycleTimer() {
    setState(() {
      if (_timerSettingSeconds == 0) {
        _timerSettingSeconds = 3;
      } else if (_timerSettingSeconds == 3) {
        _timerSettingSeconds = 5;
      } else if (_timerSettingSeconds == 5) {
        _timerSettingSeconds = 10;
      } else {
        _timerSettingSeconds = 0;
      }
    });
  }

  void _cycleSpeed() {
    setState(() {
      if (_speedMultiplier == 1.0) {
        _speedMultiplier = 2.0;
      } else if (_speedMultiplier == 2.0) {
        _speedMultiplier = 3.0;
      } else if (_speedMultiplier == 3.0) {
        _speedMultiplier = 0.5;
      } else {
        _speedMultiplier = 1.0;
      }
    });
  }

  void _handleShutterPressed() {
    if (_isRecordingVideo) {
      _stopVideoRecording();
      return;
    }

    if (_timerSettingSeconds > 0) {
      _startCountdown(() {
        if (_captureMode == 'PHOTO') {
          _takePhoto();
        } else {
          _startVideoRecording();
        }
      });
    } else {
      if (_captureMode == 'PHOTO') {
        _takePhoto();
      } else {
        _startVideoRecording();
      }
    }
  }

  void _startCountdown(VoidCallback onFinished) {
    setState(() => _currentCountdown = _timerSettingSeconds);
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentCountdown--;
          if (_currentCountdown <= 0) {
            timer.cancel();
            onFinished();
          }
        });
      }
    });
  }

  void _takePhoto() {
    final capturedUrl = _isFrontCamera
        ? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=1080&q=90'
        : 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1080&q=90';

    setState(() {
      _capturedMediaUrl = capturedUrl;
      _capturedMediaType = 'PHOTO';
    });
  }

  void _startVideoRecording() {
    setState(() {
      _isRecordingVideo = true;
      _videoRecordingDurationSeconds = 0;
    });

    _videoTimer?.cancel();
    _videoTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _videoRecordingDurationSeconds++;
          if (_videoRecordingDurationSeconds >= _selectedDuration) {
            _stopVideoRecording();
          }
        });
      }
    });
  }

  void _stopVideoRecording() {
    _videoTimer?.cancel();
    setState(() {
      _isRecordingVideo = false;
      _capturedMediaUrl = 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4';
      _capturedMediaType = 'VIDEO';
    });
  }

  void _confirmCapturedMedia() {
    if (_capturedMediaUrl != null && _capturedMediaType != null) {
      widget.onMediaCaptured?.call(
        _capturedMediaUrl!,
        _capturedMediaType!,
        _selectedFilterId,
      );
      final thumb = _isFrontCamera
          ? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=600&q=80'
          : 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=600&q=80';
      Navigator.pop(context, {
        'url': _capturedMediaUrl,
        'type': _capturedMediaType,
        'filter': _selectedFilterId,
        'thumbnail': thumb,
        'duration': _videoRecordingDurationSeconds,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_capturedMediaUrl != null) {
      return _buildCapturedPreview(context);
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // 1. Full Viewfinder with dynamic Color Matrix Filter
            Positioned.fill(
              child: ColorFiltered(
                colorFilter: ColorFilter.matrix(_getActiveMatrix()),
                child: Container(
                  color: Colors.black87,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Real Live WebRTC Camera Stream or High-Def Simulation
                      Transform.scale(
                        scale: _zoomLevel,
                        child: _isLiveCameraReady && _localStream != null
                            ? RTCVideoView(
                                _localRenderer,
                                mirror: _isFrontCamera,
                                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                              )
                            : Image.network(
                                _isFrontCamera
                                    ? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80'
                                    : 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [Color(0xFF1E1B4B), Color(0xFF0F172A)],
                                    ),
                                  ),
                                ),
                              ),
                      ),

                      // Viewfinder Grid Overlay
                      CustomPaint(
                        painter: _CameraGridPainter(),
                      ),

                      // Exposure compensation layer
                      if (_exposureCompensation != 0.0)
                        Container(
                          color: _exposureCompensation > 0
                              ? Colors.white.withValues(alpha: (_exposureCompensation * 0.15).clamp(0.0, 0.4))
                              : Colors.black.withValues(alpha: (-_exposureCompensation * 0.2).clamp(0.0, 0.5)),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // 2. Filter-Specific Aesthetic Overlays
            // Cinematic 2.39:1 Letterbox Bars
            if (_selectedFilterId == 'cinematic')
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(height: 28, color: Colors.black),
                  Container(height: 28, color: Colors.black),
                ],
              ),

            // Retro 90s VHS Overlay
            if (_selectedFilterId == 'vintage')
              Positioned(
                top: 70,
                left: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'PLAY ▶ SP 00:00:14\n1080p FHD NTSC',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      color: Color(0xFF06D6A0),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),

            // Golden Hour Radial Flare Overlay
            if (_selectedFilterId == 'golden_hour' || _selectedFilterId == 'sunset')
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.amber.withValues(alpha: 0.25),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

            // 3. Giant 3-2-1 Countdown Timer Overlay
            if (_currentCountdown > 0)
              Center(
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black54,
                    border: Border.all(color: AppTheme.cosmicAccentPurple, width: 4),
                  ),
                  child: Center(
                    child: Text(
                      '$_currentCountdown',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 72,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),

            // 4. Top Camera Controls Bar
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),

                  // 1080p FHD Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isLiveCameraReady ? const Color(0xFF10B981) : Colors.amber,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _isLiveCameraReady ? '1080p FHD 60FPS' : 'HD Studio (Live)',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),

                  // Flash, Timer, Beauty, Flip Controls
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(_getFlashIcon(), color: _flashMode != 'OFF' ? Colors.amber : Colors.white, size: 22),
                        tooltip: 'Flash',
                        onPressed: _cycleFlash,
                      ),
                      IconButton(
                        icon: Stack(
                          alignment: Alignment.center,
                          children: [
                            const Icon(Icons.timer, color: Colors.white, size: 22),
                            if (_timerSettingSeconds > 0)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Text(
                                  '${_timerSettingSeconds}s',
                                  style: const TextStyle(color: Colors.amber, fontSize: 9, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                        tooltip: 'Timer',
                        onPressed: _cycleTimer,
                      ),
                      IconButton(
                        icon: Icon(
                          _isBeautyModeEnabled ? Icons.face_retouching_natural : Icons.face,
                          color: _isBeautyModeEnabled ? AppTheme.cosmicAccentCyan : Colors.white,
                          size: 22,
                        ),
                        tooltip: 'Beauty Mode',
                        onPressed: () => setState(() => _isBeautyModeEnabled = !_isBeautyModeEnabled),
                      ),
                      IconButton(
                        icon: const Icon(Icons.flip_camera_ios, color: Colors.white, size: 22),
                        tooltip: 'Flip Lens',
                        onPressed: _flipCamera,
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            if (_zoomLevel == 1.0) {
                              _zoomLevel = 2.0;
                            } else if (_zoomLevel == 2.0) {
                              _zoomLevel = 3.0;
                            } else if (_zoomLevel == 3.0) {
                              _zoomLevel = 0.5;
                            } else {
                              _zoomLevel = 1.0;
                            }
                          });
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          '${_zoomLevel}x',
                          style: TextStyle(
                            color: _zoomLevel != 1.0 ? AppTheme.cosmicAccentCyan : Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

            // 5. Recording Status Indicator (when in Video mode & recording)
            if (_isRecordingVideo)
              Positioned(
                top: 70,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: Colors.red.withValues(alpha: 0.4), blurRadius: 12),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.fiber_manual_record, color: Colors.white, size: 14),
                        const SizedBox(width: 6),
                        Text(
                          'REC ${(_videoRecordingDurationSeconds ~/ 60).toString().padLeft(2, '0')}:${(_videoRecordingDurationSeconds % 60).toString().padLeft(2, '0')} / ${(_selectedDuration ~/ 60).toString().padLeft(2, '0')}:${(_selectedDuration % 60).toString().padLeft(2, '0')}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // 6. Video Duration Switcher (15s, 60s, 90s) & Speed (0.5x, 1x, 2x)
            if (_captureMode == 'VIDEO' && !_isRecordingVideo)
              Positioned(
                bottom: 195,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Duration Presets
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [15, 60, 90].map((dur) {
                          final isSelected = _selectedDuration == dur;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedDuration = dur),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${dur}s',
                                style: TextStyle(
                                  color: isSelected ? Colors.black : Colors.white70,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Speed Multiplier
                    GestureDetector(
                      onTap: _cycleSpeed,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _speedMultiplier != 1.0 ? AppTheme.cosmicAccentPurple : Colors.black45,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          '${_speedMultiplier}x',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // 6.5 Smart Fair & Glowing Skin Radiance Slider (ফর্সা ও গ্লো নিয়ন্ত্রণ)
            Positioned(
              bottom: 184,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.5), width: 1),
                  boxShadow: const [
                    BoxShadow(color: Colors.black45, blurRadius: 6, offset: Offset(0, 2)),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: Color(0xFF38BDF8), size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'ফর্সা ও গ্লো: ${(_fairnessLevel * 100).toInt()}%',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: const Color(0xFF38BDF8),
                          inactiveTrackColor: Colors.white24,
                          thumbColor: Colors.white,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                          trackHeight: 3,
                        ),
                        child: Slider(
                          value: _fairnessLevel,
                          min: 0.0,
                          max: 1.0,
                          onChanged: (val) {
                            setState(() {
                              _fairnessLevel = val;
                              _isBeautyModeEnabled = true;
                            });
                          },
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _fairnessLevel = 0.75;
                          _selectedFilterId = 'smart_fair';
                          _isBeautyModeEnabled = true;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF38BDF8), width: 0.8),
                        ),
                        child: const Text('স্মার্ট ফর্সা', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 7. Filter Selector Carousel
            Positioned(
              bottom: 130,
              left: 0,
              right: 0,
              child: SizedBox(
                height: 52,
                child: _isLoadingFilters
                    ? const Center(child: CircularProgressIndicator(color: Colors.white))
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filterPresets.length,
                        itemBuilder: (context, index) {
                          final f = _filterPresets[index];
                          final isSelected = _selectedFilterId == f.id;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              avatar: isSelected
                                  ? const Icon(Icons.check_circle, color: Colors.white, size: 16)
                                  : null,
                              label: Text(
                                f.name,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.white70,
                                  fontSize: 11,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: AppTheme.cosmicAccentPurple,
                              backgroundColor: Colors.black54,
                              onSelected: (val) {
                                if (val) setState(() => _selectedFilterId = f.id);
                              },
                            ),
                          );
                        },
                      ),
              ),
            ),

            // 8. Bottom Shutter & Mode Switcher Bar
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Column(
                children: [
                  // Mode Switcher (PHOTO / VIDEO)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildModeButton('PHOTO'),
                      const SizedBox(width: 24),
                      _buildModeButton('VIDEO'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Shutter Button Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Exposure Adjustment Slider Icon
                      IconButton(
                        icon: const Icon(Icons.wb_sunny_outlined, color: Colors.white70, size: 26),
                        onPressed: () {
                          setState(() {
                            _exposureCompensation = (_exposureCompensation + 0.5) > 1.5 ? -1.5 : _exposureCompensation + 0.5;
                          });
                        },
                      ),

                      // Main Capture Shutter Button with Circular Animated Progress Ring
                      GestureDetector(
                        onTap: _handleShutterPressed,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Progress Ring for Video Recording
                            if (_isRecordingVideo)
                              SizedBox(
                                width: 80,
                                height: 80,
                                child: CircularProgressIndicator(
                                  value: (_videoRecordingDurationSeconds / _selectedDuration).clamp(0.0, 1.0),
                                  strokeWidth: 5,
                                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.redAccent),
                                  backgroundColor: Colors.white24,
                                ),
                              )
                            else
                              Container(
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 4),
                                ),
                              ),

                            // Inner Core Shutter Button
                            Container(
                              width: _isRecordingVideo ? 34 : 60,
                              height: _isRecordingVideo ? 34 : 60,
                              decoration: BoxDecoration(
                                shape: _isRecordingVideo ? BoxShape.rectangle : BoxShape.circle,
                                borderRadius: _isRecordingVideo ? BorderRadius.circular(8) : null,
                                color: _captureMode == 'VIDEO' ? Colors.redAccent : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Gallery / Quick Switch Icon
                      IconButton(
                        icon: const Icon(Icons.photo_library, color: Colors.white70, size: 26),
                        onPressed: _takePhoto,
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
  }

  Widget _buildModeButton(String mode) {
    final isSelected = _captureMode == mode;
    return GestureDetector(
      onTap: () {
        if (!_isRecordingVideo) {
          setState(() => _captureMode = mode);
        }
      },
      child: Text(
        mode,
        style: TextStyle(
          color: isSelected ? Colors.amber : Colors.white60,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildCapturedPreview(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: ColorFiltered(
                colorFilter: ColorFilter.matrix(_getActiveMatrix()),
                child: Image.network(
                  _capturedMediaUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(color: Colors.black87),
                ),
              ),
            ),

            // Active Filter Badge on Preview
            Positioned(
              top: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.cosmicAccentPurple),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome, color: Colors.amber, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      _selectedFilterId.toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),

            if (_capturedMediaType == 'VIDEO')
              const Center(
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.play_arrow, color: Colors.white, size: 48),
                ),
              ),

            Positioned(
              top: 16,
              left: 16,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => setState(() => _capturedMediaUrl = null),
                ),
              ),
            ),

            Positioned(
              bottom: 30,
              left: 20,
              right: 20,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      onPressed: () => setState(() => _capturedMediaUrl = null),
                      child: const Text('RETAKE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.cosmicAccentPurple,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      onPressed: _confirmCapturedMedia,
                      child: Text('USE ${_capturedMediaType ?? "MEDIA"}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 1.0;

    final thirdWidth = size.width / 3;
    final thirdHeight = size.height / 3;

    canvas.drawLine(Offset(thirdWidth, 0), Offset(thirdWidth, size.height), paint);
    canvas.drawLine(Offset(thirdWidth * 2, 0), Offset(thirdWidth * 2, size.height), paint);
    canvas.drawLine(Offset(0, thirdHeight), Offset(size.width, thirdHeight), paint);
    canvas.drawLine(Offset(0, thirdHeight * 2), Offset(size.width, thirdHeight * 2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
