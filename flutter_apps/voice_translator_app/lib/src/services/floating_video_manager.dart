import 'package:flutter/material.dart';

import '../models.dart';
import '../screens/full_video_player_screen.dart';

class FloatingVideoManager extends ChangeNotifier {
  static final FloatingVideoManager instance = FloatingVideoManager._internal();

  FloatingVideoManager._internal();

  FullVideoModel? _activeVideo;
  bool _isPlaying = true;
  bool _isAudioOnly = false;
  int _currentPositionSeconds = 0;
  bool _isMinimized = false;

  FullVideoModel? get activeVideo => _activeVideo;
  bool get isPlaying => _isPlaying;
  bool get isAudioOnly => _isAudioOnly;
  int get currentPositionSeconds => _currentPositionSeconds;
  bool get isMinimized => _isMinimized && _activeVideo != null;

  void playVideo(FullVideoModel video, {bool isMinimized = false, int startPositionSeconds = 0}) {
    _activeVideo = video;
    _isPlaying = true;
    _isMinimized = isMinimized;
    _currentPositionSeconds = startPositionSeconds;
    notifyListeners();
  }

  void minimize() {
    if (_activeVideo != null) {
      _isMinimized = true;
      notifyListeners();
    }
  }

  void maximize(BuildContext context) {
    if (_activeVideo != null) {
      _isMinimized = false;
      notifyListeners();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => FullVideoPlayerScreen(video: _activeVideo!),
        ),
      );
    }
  }

  void close() {
    _activeVideo = null;
    _isPlaying = false;
    _isMinimized = false;
    _isAudioOnly = false;
    _currentPositionSeconds = 0;
    notifyListeners();
  }

  void togglePlayPause() {
    _isPlaying = !_isPlaying;
    notifyListeners();
  }

  void toggleAudioOnly() {
    _isAudioOnly = !_isAudioOnly;
    notifyListeners();
  }

  void setAudioOnly(bool value) {
    _isAudioOnly = value;
    notifyListeners();
  }

  void updatePosition(int seconds) {
    _currentPositionSeconds = seconds;
    notifyListeners();
  }
}
