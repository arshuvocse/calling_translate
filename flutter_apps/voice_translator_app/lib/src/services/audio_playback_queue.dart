import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'platform_audio_bridge.dart';
import 'realtime_voice_changer_service.dart';

class AudioChunkItem {
  final String utteranceId;
  final int longSequence;
  final String audioBase64;
  final String text;
  final String sourceText;
  final String sourceLanguage;
  final String targetLanguage;
  final int durationMs;
  final int timestamp;

  AudioChunkItem({
    this.utteranceId = '',
    required this.longSequence,
    required this.audioBase64,
    required this.text,
    this.sourceText = '',
    this.sourceLanguage = '',
    this.targetLanguage = '',
    this.durationMs = 0,
    this.timestamp = 0,
  });
}

class AudioPlaybackQueue {
  final AudioPlayer _player;
  final Queue<AudioChunkItem> _queue = Queue<AudioChunkItem>();
  final Set<String> _processedChunkKeys = <String>{};

  String _currentUtteranceId = '';
  int _lastPlayedSequence = -1;
  bool _isPlaying = false;
  bool _isMuted = false;
  VoiceChangerPreset _voicePreset = RealtimeVoiceChangerService.presets.first;

  final ValueNotifier<bool> isPlayingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String> currentSubtitleNotifier = ValueNotifier<String>('');
  final ValueNotifier<String> currentOriginalSubtitleNotifier = ValueNotifier<String>('');

  AudioPlaybackQueue({AudioPlayer? player}) : _player = player ?? AudioPlayer() {
    _player.onPlayerComplete.listen((_) => _onChunkCompleted());
    _player.onPlayerStateChanged.listen((state) {
      final active = state == PlayerState.playing;
      _isPlaying = active;
      isPlayingNotifier.value = active;
    });
  }

  bool get isPlaying => _isPlaying;
  bool get isMuted => _isMuted;
  int get queueLength => _queue.length;
  VoiceChangerPreset get voicePreset => _voicePreset;

  void setVoicePreset(VoiceChangerPreset preset) {
    _voicePreset = preset;
    PlatformAudioBridge.setVoicePreset(preset);
    try {
      _player.setPlaybackRate(preset.playbackRate.clamp(0.5, 2.0));
    } catch (_) {}
  }

  /// Plays a standalone audio sample (e.g. voice effect preview) immediately.
  Future<void> playSampleBytes(Uint8List bytes) async {
    if (bytes.isEmpty || _isMuted) return;
    if (kIsWeb) {
      final played = PlatformAudioBridge.playBase64WithEffect(
        base64Encode(bytes),
        _voicePreset,
        () {},
      );
      if (played) return;
    }
    try {
      await _player.setPlaybackRate(_voicePreset.playbackRate.clamp(0.5, 2.0));
      await _player.play(BytesSource(bytes));
    } catch (e) {
      debugPrint('[AudioQueue] Sample playback exception: $e');
    }
  }

  void setMuted(bool muted) {
    _isMuted = muted;
    if (muted && _isPlaying) {
      _player.stop();
      _isPlaying = false;
      isPlayingNotifier.value = false;
    }
  }

  void enqueueChunk(AudioChunkItem chunk) {
    if (chunk.audioBase64.isEmpty) return;

    // Duplicate protection
    final chunkKey = '${chunk.longSequence}_${chunk.text}';
    if (_processedChunkKeys.contains(chunkKey)) {
      debugPrint('[AudioQueue] Discarding duplicate chunk: $chunkKey');
      return;
    }
    _processedChunkKeys.add(chunkKey);
    if (_processedChunkKeys.length > 500) {
      _processedChunkKeys.clear();
    }

    // Utterance isolation and stream switching
    if (chunk.utteranceId.isNotEmpty && chunk.utteranceId != _currentUtteranceId) {
      debugPrint('[AudioQueue] Switching utterance stream to: ${chunk.utteranceId}');
      _queue.clear();
      _currentUtteranceId = chunk.utteranceId;
      _lastPlayedSequence = chunk.longSequence > 0 ? (chunk.longSequence - 1) : -1;
    }

    // Out-of-order & stale chunk protection within same utterance
    if (chunk.longSequence > 0 && chunk.longSequence <= _lastPlayedSequence) {
      debugPrint('[AudioQueue] Discarding stale audio chunk seq: ${chunk.longSequence}');
      return;
    }

    // Keep queue short (max 2 items) so playback never drifts behind real-time speech
    while (_queue.length >= 2) {
      _queue.removeFirst();
    }

    _queue.add(chunk);
    _processQueue();
  }

  Future<void> _processQueue() async {
    if (_isPlaying || _queue.isEmpty || _isMuted) return;

    final next = _queue.removeFirst();
    _lastPlayedSequence = next.longSequence;
    _currentUtteranceId = next.utteranceId;
    _isPlaying = true;
    isPlayingNotifier.value = true;

    if (next.text.isNotEmpty) {
      currentSubtitleNotifier.value = next.text;
    }
    if (next.sourceText.isNotEmpty) {
      currentOriginalSubtitleNotifier.value = next.sourceText;
    }

    try {
      if (kIsWeb) {
        final played = PlatformAudioBridge.playBase64WithEffect(
          next.audioBase64,
          _voicePreset,
          _onChunkCompleted,
        );
        if (played) return;
      }

      final rawBytes = base64Decode(next.audioBase64);
      final isMp3 = rawBytes.length >= 3 &&
          ((rawBytes[0] == 0x49 && rawBytes[1] == 0x44 && rawBytes[2] == 0x33) ||
           (rawBytes[0] == 0xFF && (rawBytes[1] & 0xE0) == 0xE0));

      final bytes = isMp3
          ? rawBytes
          : RealtimeVoiceChangerService.transformWavIfApplicable(
              rawBytes,
              _voicePreset,
            );
      if (bytes.isNotEmpty) {
        await _player.setPlaybackRate(_voicePreset.playbackRate.clamp(0.5, 2.0));
        await _player.play(BytesSource(bytes, mimeType: isMp3 ? 'audio/mpeg' : 'audio/wav'));
      } else {
        _onChunkCompleted();
      }
    } catch (e) {
      debugPrint('[AudioQueue] Playback exception: $e');
      _onChunkCompleted();
    }
  }

  void _onChunkCompleted() {
    _isPlaying = false;
    isPlayingNotifier.value = false;
    if (_queue.isNotEmpty) {
      // 25ms jitter buffer gap between chunks for smooth continuous speech flow
      Future.delayed(const Duration(milliseconds: 25), () {
        _processQueue();
      });
    }
  }

  void clear() {
    _queue.clear();
    _processedChunkKeys.clear();
    _player.stop();
    _isPlaying = false;
    _currentUtteranceId = '';
    _lastPlayedSequence = -1;
    isPlayingNotifier.value = false;
    currentSubtitleNotifier.value = '';
    currentOriginalSubtitleNotifier.value = '';
  }

  void dispose() {
    clear();
    isPlayingNotifier.dispose();
    currentSubtitleNotifier.dispose();
    currentOriginalSubtitleNotifier.dispose();
    _player.dispose();
  }
}
