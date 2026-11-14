import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../app_state.dart';
import '../services/audio_playback_queue.dart';
import '../services/language_config.dart';
import '../services/realtime_voice_changer_service.dart';
import '../theme/app_theme.dart';
import 'voice_changer_sheet.dart';

/// Self-contained Live Face-to-Face Speech & Text Interpreter panel with
/// Real-Time Voice Changer FX, Microphone PCM16 capture, and backend speech-to-speech pipeline.
class LiveInterpreterPanel extends StatefulWidget {
  final String sourceLang;
  final String targetLang;
  final VoidCallback onOpenLanguageSelector;
  final VoidCallback onSwapLanguages;

  const LiveInterpreterPanel({
    super.key,
    required this.sourceLang,
    required this.targetLang,
    required this.onOpenLanguageSelector,
    required this.onSwapLanguages,
  });

  @override
  State<LiveInterpreterPanel> createState() => _LiveInterpreterPanelState();
}

class _LiveInterpreterPanelState extends State<LiveInterpreterPanel> {
  final TextEditingController _inputController = TextEditingController();
  final AudioPlaybackQueue _playbackQueue = AudioPlaybackQueue();
  final AudioRecorder _recorder = AudioRecorder();

  final List<Map<String, dynamic>> _translationHistory = [];
  VoiceChangerPreset _voicePreset = RealtimeVoiceChangerService.presets.first;

  bool _isTranslating = false;
  bool _isRecordingMic = false;
  String? _statusError;
  StreamSubscription<Uint8List>? _micSub;
  final List<int> _capturedPcm = <int>[];
  int _seqCounter = 0;

  @override
  void dispose() {
    _micSub?.cancel();
    _recorder.dispose();
    _playbackQueue.dispose();
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _openVoiceChanger() async {
    final chosen = await showVoiceChangerModal(
      context,
      currentPreset: _voicePreset,
      onPreviewAudio: (preset) async {
        _playbackQueue.setVoicePreset(preset);
        final sampleWav = RealtimeVoiceChangerService.generateSampleVoiceWave(
          durationMs: 750,
          preset: preset,
        );
        await _playbackQueue.playSampleBytes(sampleWav);
      },
    );
    if (chosen != null && mounted) {
      setState(() => _voicePreset = chosen);
      _playbackQueue.setVoicePreset(chosen);
    }
  }

  Future<void> _translateTypedText(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _isTranslating) return;

    setState(() {
      _isTranslating = true;
      _statusError = null;
    });

    try {
      final appState = context.read<AppState>();
      final translated = await appState.api.translateText(
        text,
        sourceLanguage: widget.sourceLang,
        targetLanguage: widget.targetLang,
      );

      if (!mounted) return;
      if (translated == null || translated.trim().isEmpty) {
        setState(() {
          _statusError =
              'Translation service unavailable. Check internet connection and try again.';
        });
        return;
      }

      setState(() {
        _translationHistory.insert(0, {
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'sourceText': text,
          'sourceLang': widget.sourceLang,
          'targetText': translated,
          'targetLang': widget.targetLang,
          'voicePresetName': _voicePreset.name,
          'audioBase64': '',
          'timestamp': DateTime.now(),
        });
        _inputController.clear();
      });
    } finally {
      if (mounted) {
        setState(() => _isTranslating = false);
      }
    }
  }

  Future<void> _toggleMicCapture() async {
    if (_isRecordingMic) {
      await _stopMicAndTranslate();
      return;
    }

    setState(() => _statusError = null);

    try {
      final hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        if (mounted) {
          setState(() {
            _statusError =
                'Microphone permission is required for live speech interpretation.';
          });
        }
        return;
      }

      _capturedPcm.clear();
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );

      _micSub = stream.listen(
        (chunk) {
          _capturedPcm.addAll(chunk);
        },
        onError: (err) {
          if (mounted) {
            setState(() {
              _isRecordingMic = false;
              _statusError = 'Microphone stream error: $err';
            });
          }
        },
      );

      if (mounted) {
        setState(() => _isRecordingMic = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRecordingMic = false;
          _statusError =
              'Live PCM microphone capture is unavailable on this browser/device ($e). You can still translate using the text field above.';
        });
      }
    }
  }

  Future<void> _stopMicAndTranslate() async {
    await _micSub?.cancel();
    _micSub = null;
    try {
      await _recorder.stop();
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _isRecordingMic = false;
      _isTranslating = true;
    });

    try {
      if (_capturedPcm.length < 1600) {
        setState(() {
          _statusError = 'No speech detected. Hold or speak clearly and try again.';
        });
        return;
      }

      final appState = context.read<AppState>();
      final token = appState.currentUser?.token;
      final userId = appState.currentUser?.userId;
      if (token == null || userId == null) {
        setState(() {
          _statusError = 'Sign in required to run live AI speech translation.';
        });
        return;
      }

      final rawPcm = Uint8List.fromList(_capturedPcm);
      final modifiedPcm = RealtimeVoiceChangerService.transformPcm16(
        rawPcm,
        _voicePreset,
        sampleRate: 16000,
      );

      _seqCounter++;
      final result = await appState.api.testSpeechTranslationPipeline(
        token: token,
        callSessionId: userId,
        senderUserId: userId,
        sourceLanguage: widget.sourceLang,
        targetLanguage: widget.targetLang,
        audioBase64: base64Encode(modifiedPcm),
        sequence: _seqCounter,
      );

      if (!mounted) return;

      if (result == null) {
        setState(() {
          _statusError =
              'Speech translation backend returned no response. Please try again.';
        });
        return;
      }

      final recognized =
          (result['sourceText'] ?? result['SourceText'] ?? '').toString().trim();
      final translated =
          (result['translatedText'] ?? result['TranslatedText'] ?? '')
              .toString()
              .trim();
      final audioB64 =
          (result['translatedAudioBase64'] ?? result['TranslatedAudioBase64'] ?? '')
              .toString();

      if (translated.isEmpty && recognized.isEmpty) {
        setState(() {
          _statusError =
              'Could not recognize speech in the recorded clip. Please speak clearly.';
        });
        return;
      }

      setState(() {
        _translationHistory.insert(0, {
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'sourceText': recognized.isNotEmpty ? recognized : '[Voice Input]',
          'sourceLang': widget.sourceLang,
          'targetText': translated.isNotEmpty ? translated : recognized,
          'targetLang': widget.targetLang,
          'voicePresetName': _voicePreset.name,
          'audioBase64': audioB64,
          'timestamp': DateTime.now(),
        });
      });

      if (audioB64.isNotEmpty) {
        _playbackQueue.setVoicePreset(_voicePreset);
        _playbackQueue.enqueueChunk(
          AudioChunkItem(
            longSequence: _seqCounter,
            audioBase64: audioB64,
            text: translated,
            sourceText: recognized,
            sourceLanguage: widget.sourceLang,
            targetLanguage: widget.targetLang,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isTranslating = false);
      }
    }
  }

  Future<void> _playHistoryItemAudio(Map<String, dynamic> item) async {
    _playbackQueue.setVoicePreset(_voicePreset);
    final b64 = (item['audioBase64'] ?? '').toString();
    if (b64.isNotEmpty) {
      final raw = base64Decode(b64);
      final transformed =
          RealtimeVoiceChangerService.transformWavIfApplicable(raw, _voicePreset);
      await _playbackQueue.playSampleBytes(transformed);
    } else {
      final sampleWav = RealtimeVoiceChangerService.generateSampleVoiceWave(
        durationMs: 700,
        preset: _voicePreset,
      );
      await _playbackQueue.playSampleBytes(sampleWav);
    }
  }

  @override
  Widget build(BuildContext context) {
    final srcInfo = LanguageConfig.resolve(widget.sourceLang);
    final tgtInfo = LanguageConfig.resolve(widget.targetLang);

    return Column(
      children: [
        // Language Switch Bar
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.cosmicCardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.cosmicCardBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: InkWell(
                  onTap: widget.onOpenLanguageSelector,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SPEAKING IN',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${srcInfo.flagEmoji} ${srcInfo.displayName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.swap_horiz,
                  color: AppTheme.cosmicAccentCyan,
                  size: 26,
                ),
                onPressed: widget.onSwapLanguages,
              ),
              Expanded(
                child: InkWell(
                  onTap: widget.onOpenLanguageSelector,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'TRANSLATING TO',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${tgtInfo.flagEmoji} ${tgtInfo.displayName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: AppTheme.cosmicAccentPink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Real-Time Voice Changer & Timbre Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: VoiceChangerBadgePill(
                  preset: _voicePreset,
                  onTap: _openVoiceChanger,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Input Box
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.cosmicCardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cosmicCardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: 'Type or speak sentence to translate live...',
                      hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                      border: InputBorder.none,
                    ),
                    onSubmitted: _translateTypedText,
                  ),
                ),
                if (_isTranslating)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: AppTheme.cosmicAccentCyan,
                      strokeWidth: 2,
                    ),
                  )
                else
                  IconButton(
                    icon: const Icon(Icons.send, color: AppTheme.cosmicAccentCyan),
                    tooltip: 'Translate',
                    onPressed: () => _translateTypedText(_inputController.text),
                  ),
              ],
            ),
          ),
        ),

        if (_statusError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _statusError!,
                style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 11.5),
              ),
            ),
          ),

        const SizedBox(height: 12),

        // Real Live Voice Speak Action Hub
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: _toggleMicCapture,
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: _isRecordingMic
                          ? const [Color(0xFFEF4444), Color(0xFFF59E0B)]
                          : const [Color(0xFF7F32FF), Color(0xFF06B6D4)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_isRecordingMic
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF7F32FF))
                            .withValues(alpha: 0.5),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isRecordingMic ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isRecordingMic
                    ? 'Listening (${_voicePreset.name}) — Tap to Translate'
                    : 'Tap Mic to Speak with "${_voicePreset.name}" FX',
                style: TextStyle(
                  color: _isRecordingMic ? const Color(0xFFFCA5A5) : Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Translation Cards Log
        Expanded(
          child: _translationHistory.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.record_voice_over,
                        color: Colors.white.withValues(alpha: 0.2),
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Speak or type anything above',
                        style: TextStyle(color: Colors.white54, fontSize: 13),
                      ),
                      const Text(
                        'AI translates & applies real-time voice effects',
                        style: TextStyle(color: Colors.white24, fontSize: 11),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: _translationHistory.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = _translationHistory[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.cosmicCardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.cosmicCardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  item['sourceLang'].toString(),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item['sourceText'].toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _voicePreset.accentColor
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  item['voicePresetName'].toString(),
                                  style: TextStyle(
                                    color: _voicePreset.accentColor,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: Colors.white10, height: 16),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.cosmicAccentCyan
                                      .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  item['targetLang'].toString(),
                                  style: const TextStyle(
                                    color: AppTheme.cosmicAccentCyan,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item['targetText'].toString(),
                                  style: const TextStyle(
                                    color: AppTheme.cosmicAccentCyan,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.volume_up_rounded,
                                  color: AppTheme.cosmicAccentCyan,
                                  size: 20,
                                ),
                                tooltip: 'Play with ${_voicePreset.name}',
                                onPressed: () => _playHistoryItemAudio(item),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

