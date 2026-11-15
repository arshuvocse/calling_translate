import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:signalr_netcore/signalr_client.dart' as signalr;

import '../api_client.dart';
import '../config.dart';
import 'language_config.dart';
import 'platform_audio_bridge.dart';
import 'realtime_voice_changer_service.dart';

class ConferenceParticipant {
  final String userId;
  final String displayName;
  final String languageCode;
  final bool isMuted;
  final bool isSpeaking;
  final bool isHandRaised;
  final bool isCameraOn;
  final bool isHost;
  final bool isSelf;

  const ConferenceParticipant({
    required this.userId,
    required this.displayName,
    required this.languageCode,
    this.isMuted = false,
    this.isSpeaking = false,
    this.isHandRaised = false,
    this.isCameraOn = true,
    this.isHost = false,
    this.isSelf = false,
  });

  SupportedLanguage get language => LanguageConfig.resolve(languageCode);

  ConferenceParticipant copyWith({
    String? displayName,
    String? languageCode,
    bool? isMuted,
    bool? isSpeaking,
    bool? isHandRaised,
    bool? isCameraOn,
    bool? isHost,
  }) {
    return ConferenceParticipant(
      userId: userId,
      displayName: displayName ?? this.displayName,
      languageCode: languageCode ?? this.languageCode,
      isMuted: isMuted ?? this.isMuted,
      isSpeaking: isSpeaking ?? this.isSpeaking,
      isHandRaised: isHandRaised ?? this.isHandRaised,
      isCameraOn: isCameraOn ?? this.isCameraOn,
      isHost: isHost ?? this.isHost,
      isSelf: isSelf,
    );
  }
}

class ConferenceCaption {
  final String id;
  final String senderUserId;
  final String senderName;
  final String sourceLanguage;
  final String targetLanguage;
  final String originalText;
  final String translatedText;
  final DateTime timestamp;
  final bool isSelf;

  const ConferenceCaption({
    required this.id,
    required this.senderUserId,
    required this.senderName,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.originalText,
    required this.translatedText,
    required this.timestamp,
    required this.isSelf,
  });

  SupportedLanguage get sourceLangInfo => LanguageConfig.resolve(sourceLanguage);
  SupportedLanguage get targetLangInfo => LanguageConfig.resolve(targetLanguage);
}

/// Real-time multi-country conference service for Voice & Video group rooms.
/// Connects via SignalR CallHub (`JoinMeeting` / `MeetingAction` / `LeaveMeeting`)
/// and translates every speaker's speech into each listener's selected country language.
class GroupConferenceService extends ChangeNotifier {
  static const String _payloadPrefix = 'conf_json:';
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final ApiClient api;
  final String token;
  final String myUserId;
  final String myDisplayName;
  final String roomName;
  final String roomGuid;
  final bool isVideoRoom;

  signalr.HubConnection? _connection;
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Uint8List>? _audioStreamSub;
  Timer? _clockTimer;
  Timer? _micFlushTimer;
  final List<int> _pcmBuffer = [];
  int _sequence = 0;

  bool _disposed = false;
  bool _connected = false;
  bool _isMuted = false;
  bool _isSpeakerOn = true;
  bool _isCameraOn = true;
  bool _isScreenSharing = false;
  bool _isHandRaised = false;
  bool _isRoomLocked = false;
  bool _autoSpeakTranslations = true;
  bool _isCapturingLiveSpeech = false;
  int _elapsedSeconds = 0;
  String _statusLabel = 'Connecting conference...';
  late SupportedLanguage _myLanguage;
  VoiceChangerPreset _voicePreset = RealtimeVoiceChangerService.presets.first;

  final Map<String, ConferenceParticipant> _participants = {};
  final List<ConferenceCaption> _captions = [];

  GroupConferenceService({
    required this.api,
    required this.token,
    required this.myUserId,
    required this.myDisplayName,
    required this.roomName,
    String? roomIdOrCode,
    required this.isVideoRoom,
    String initialLanguageCode = 'bn-BD',
  }) : roomGuid = resolveRoomGuid(roomIdOrCode ?? roomName) {
    _myLanguage = LanguageConfig.resolve(initialLanguageCode);
    _participants[myUserId] = ConferenceParticipant(
      userId: myUserId,
      displayName: myDisplayName,
      languageCode: _myLanguage.code,
      isMuted: _isMuted,
      isCameraOn: isVideoRoom ? _isCameraOn : false,
      isHost: true,
      isSelf: true,
    );
  }

  /// Resolves any room UUID or human room code/name to a deterministic valid GUID
  /// so CallHub's `JoinMeeting(Guid roomId)` always routes matching rooms together.
  static String resolveRoomGuid(String roomIdOrCode) {
    final trimmed = roomIdOrCode.trim();
    if (_uuidRegex.hasMatch(trimmed)) {
      return trimmed.toLowerCase();
    }
    final normalized = (trimmed.isEmpty ? 'skayhigh-global-room' : trimmed).toLowerCase();
    final bytes = utf8.encode('skayhigh-room:$normalized');
    final hexParts = List<int>.filled(16, 0);
    for (int i = 0; i < bytes.length; i++) {
      final slot = i % 16;
      hexParts[slot] = (hexParts[slot] * 31 + bytes[i] + i) & 0xFF;
    }
    hexParts[6] = (hexParts[6] & 0x0F) | 0x40;
    hexParts[8] = (hexParts[8] & 0x3F) | 0x80;
    final hex = hexParts.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  bool get isConnected => _connected;
  bool get isMuted => _isMuted;
  bool get isSpeakerOn => _isSpeakerOn;
  bool get isCameraOn => _isCameraOn;
  bool get isScreenSharing => _isScreenSharing;
  bool get isHandRaised => _isHandRaised;
  bool get isRoomLocked => _isRoomLocked;
  bool get autoSpeakTranslations => _autoSpeakTranslations;
  bool get isCapturingLiveSpeech => _isCapturingLiveSpeech;
  int get elapsedSeconds => _elapsedSeconds;
  String get statusLabel => _statusLabel;
  SupportedLanguage get myLanguage => _myLanguage;
  VoiceChangerPreset get voicePreset => _voicePreset;
  List<ConferenceParticipant> get participants => _participants.values.toList(growable: false);
  List<ConferenceCaption> get captions => List.unmodifiable(_captions);

  List<SupportedLanguage> get activeCountries {
    final seen = <String, SupportedLanguage>{};
    for (final p in _participants.values) {
      seen[p.languageCode] = p.language;
    }
    return seen.values.toList(growable: false);
  }

  String get formattedElapsed {
    final m = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> connect() async {
    _clockTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      _elapsedSeconds += 1;
      notifyListeners();
    });

    if (token.isEmpty || token == 'demo-token-qa') {
      _connected = true;
      _statusLabel = 'Live Multi-Language Room (${_myLanguage.flagEmoji} ${_myLanguage.code})';
      notifyListeners();
      return;
    }

    try {
      final connection = signalr.HubConnectionBuilder()
          .withUrl(
            AppConfig.hub('/hubs/calls'),
            options: signalr.HttpConnectionOptions(
              accessTokenFactory: () async => token,
            ),
          )
          .withAutomaticReconnect()
          .build();

      connection.on('ParticipantJoined', (args) {
        final payload = _extractMap(args);
        final joinedId = (payload?['userId'] ?? payload?['UserId'])?.toString() ?? '';
        if (joinedId.isNotEmpty && joinedId != myUserId) {
          _participants.putIfAbsent(
            joinedId,
            () => ConferenceParticipant(
              userId: joinedId,
              displayName: 'Guest ${joinedId.substring(0, joinedId.length >= 4 ? 4 : joinedId.length)}',
              languageCode: 'en-US',
            ),
          );
          notifyListeners();
          _broadcastPresence();
        }
      });

      connection.on('ParticipantLeft', (args) {
        final payload = _extractMap(args);
        final leftId = (payload?['userId'] ?? payload?['UserId'])?.toString() ?? '';
        if (leftId.isNotEmpty && leftId != myUserId) {
          _participants.remove(leftId);
          notifyListeners();
        }
      });

      connection.on('MeetingActionReceived', (args) {
        final payload = _extractMap(args);
        if (payload == null) return;
        final callerId = (payload['callerUserId'] ?? payload['CallerUserId'])?.toString() ?? '';
        final action = (payload['action'] ?? payload['Action'])?.toString() ?? '';
        if (action.isEmpty) return;
        unawaited(handleIncomingAction(callerId, action));
      });

      connection.onreconnected(({connectionId}) async {
        await _joinHubRoom(connection);
      });

      await connection.start();
      _connection = connection;
      await _joinHubRoom(connection);
      _connected = true;
      _statusLabel = 'Live Global Conference • ${_myLanguage.flagEmoji} ${_myLanguage.displayName}';
      notifyListeners();
    } catch (e) {
      _connected = false;
      _statusLabel = 'Conference offline/local mode (${_myLanguage.flagEmoji} ${_myLanguage.code})';
      notifyListeners();
    }
  }

  Future<void> _joinHubRoom(signalr.HubConnection connection) async {
    try {
      await connection.invoke('JoinMeeting', args: [roomGuid]);
      await _broadcastPresence();
    } catch (_) {}
  }

  Future<void> setMyLanguage(SupportedLanguage lang) async {
    _myLanguage = lang;
    final self = _participants[myUserId];
    if (self != null) {
      _participants[myUserId] = self.copyWith(languageCode: lang.code);
    }
    _statusLabel = 'Listening & Speaking in ${lang.flagEmoji} ${lang.displayName}';
    notifyListeners();
    await _broadcastPresence();

    if (_isCapturingLiveSpeech && kIsWeb) {
      PlatformAudioBridge.stopWebSpeechRecognition();
      _startWebRecognition();
    }
  }

  void setVoicePreset(VoiceChangerPreset preset) {
    _voicePreset = preset;
    PlatformAudioBridge.setVoicePreset(preset);
    notifyListeners();
  }

  void toggleAutoSpeakTranslations() {
    _autoSpeakTranslations = !_autoSpeakTranslations;
    if (!_autoSpeakTranslations) {
      unawaited(PlatformAudioBridge.stopSpeaking());
    }
    notifyListeners();
  }

  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    final self = _participants[myUserId];
    if (self != null) {
      _participants[myUserId] = self.copyWith(isMuted: _isMuted, isSpeaking: !_isMuted && _isCapturingLiveSpeech);
    }
    if (_isMuted && _isCapturingLiveSpeech) {
      await stopLiveMicTranslation();
    }
    notifyListeners();
    await _broadcastPresence();
  }

  void toggleSpeaker() {
    _isSpeakerOn = !_isSpeakerOn;
    if (!_isSpeakerOn) {
      unawaited(PlatformAudioBridge.stopSpeaking());
    }
    notifyListeners();
  }

  Future<void> toggleCamera() async {
    _isCameraOn = !_isCameraOn;
    final self = _participants[myUserId];
    if (self != null) {
      _participants[myUserId] = self.copyWith(isCameraOn: _isCameraOn);
    }
    notifyListeners();
    await _broadcastPresence();
  }

  Future<void> toggleScreenShare() async {
    _isScreenSharing = !_isScreenSharing;
    notifyListeners();
    await _sendJsonAction({'t': 'screen', 'n': myDisplayName, 'on': _isScreenSharing});
  }

  Future<void> toggleHandRaise() async {
    _isHandRaised = !_isHandRaised;
    final self = _participants[myUserId];
    if (self != null) {
      _participants[myUserId] = self.copyWith(isHandRaised: _isHandRaised);
    }
    notifyListeners();
    await _broadcastPresence();
  }

  Future<void> toggleRoomLock() async {
    _isRoomLocked = !_isRoomLocked;
    notifyListeners();
    await _sendJsonAction({'t': 'lock', 'on': _isRoomLocked});
  }

  Future<void> muteAllParticipants() async {
    for (final entry in _participants.entries.toList()) {
      if (!entry.value.isSelf) {
        _participants[entry.key] = entry.value.copyWith(isMuted: true, isSpeaking: false);
      }
    }
    notifyListeners();
    await _sendJsonAction({'t': 'mute_all'});
  }

  Future<void> lowerAllHands() async {
    _isHandRaised = false;
    for (final entry in _participants.entries.toList()) {
      _participants[entry.key] = entry.value.copyWith(isHandRaised: false);
    }
    notifyListeners();
    await _sendJsonAction({'t': 'lower_hands'});
  }

  Future<void> toggleLiveMicTranslation() async {
    if (_isCapturingLiveSpeech) {
      await stopLiveMicTranslation();
    } else {
      await startLiveMicTranslation();
    }
  }

  Future<void> startLiveMicTranslation() async {
    if (_isCapturingLiveSpeech) return;
    _isMuted = false;
    _isCapturingLiveSpeech = true;
    final self = _participants[myUserId];
    if (self != null) {
      _participants[myUserId] = self.copyWith(isMuted: false, isSpeaking: true);
    }
    notifyListeners();
    await _broadcastPresence();

    if (kIsWeb && _startWebRecognition()) {
      return;
    }

    // Fallback (Android / non-SpeechRecognition browsers): record PCM16 stream & send via test-pipeline STT
    try {
      final hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        _statusLabel = 'Mic permission needed — you can also type below to translate & speak live';
        _isCapturingLiveSpeech = false;
        notifyListeners();
        return;
      }

      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );

      _pcmBuffer.clear();
      _audioStreamSub = stream.listen((chunk) {
        _pcmBuffer.addAll(chunk);
        if (_pcmBuffer.length >= 64000) {
          unawaited(_flushPcmToSpeech());
        }
      });

      _micFlushTimer?.cancel();
      _micFlushTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (_pcmBuffer.length >= 16000) {
          unawaited(_flushPcmToSpeech());
        }
      });
    } catch (_) {
      _statusLabel = 'Live mic stream unavailable — use quick speech bar below';
      _isCapturingLiveSpeech = false;
      notifyListeners();
    }
  }

  bool _startWebRecognition() {
    return PlatformAudioBridge.startWebSpeechRecognition(
      _myLanguage.googleSttCode,
      onTranscript: (text) {
        if (text.trim().isNotEmpty && !_isMuted) {
          unawaited(speakAndBroadcast(text));
        }
      },
      onStatus: (status) {
        if (_disposed) return;
        if (status == 'unsupported') {
          _statusLabel = 'Browser voice bar ready — type or speak in ${_myLanguage.flagEmoji} ${_myLanguage.code}';
          notifyListeners();
        }
      },
    );
  }

  Future<void> stopLiveMicTranslation() async {
    _isCapturingLiveSpeech = false;
    PlatformAudioBridge.stopWebSpeechRecognition();
    _micFlushTimer?.cancel();
    _micFlushTimer = null;
    await _audioStreamSub?.cancel();
    _audioStreamSub = null;
    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } catch (_) {}
    _pcmBuffer.clear();

    final self = _participants[myUserId];
    if (self != null) {
      _participants[myUserId] = self.copyWith(isSpeaking: false);
    }
    notifyListeners();
    await _broadcastPresence();
  }

  Future<void> _flushPcmToSpeech() async {
    if (_pcmBuffer.isEmpty || token.isEmpty || token == 'demo-token-qa') {
      _pcmBuffer.clear();
      return;
    }
    final bytes = Uint8List.fromList(_pcmBuffer);
    _pcmBuffer.clear();
    _sequence += 1;

    final result = await api.testSpeechTranslationPipeline(
      token: token,
      callSessionId: roomGuid,
      senderUserId: myUserId,
      sourceLanguage: _myLanguage.code,
      targetLanguage: _myLanguage.code,
      audioBase64: base64Encode(bytes),
      sequence: _sequence,
      audioFormat: 'pcm16',
    );

    final recognized = result?['recognizedText']?.toString().trim() ?? '';
    if (recognized.isNotEmpty) {
      await speakAndBroadcast(recognized);
    }
  }

  /// Speaks / broadcasts a phrase from the current user in [_myLanguage.code]
  /// so every connected participant in any country automatically receives translated
  /// text + spoken audio in their own selected country language.
  Future<void> speakAndBroadcast(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;

    _captions.insert(
      0,
      ConferenceCaption(
        id: '${DateTime.now().microsecondsSinceEpoch}-self',
        senderUserId: myUserId,
        senderName: myDisplayName,
        sourceLanguage: _myLanguage.code,
        targetLanguage: _myLanguage.code,
        originalText: clean,
        translatedText: clean,
        timestamp: DateTime.now(),
        isSelf: true,
      ),
    );
    if (_captions.length > 60) {
      _captions.removeRange(60, _captions.length);
    }
    notifyListeners();

    await _sendJsonAction({
      't': 'speech',
      'n': myDisplayName,
      'l': _myLanguage.code,
      'txt': clean,
    });
  }

  Future<void> handleIncomingAction(String callerUserId, String action) async {
    if (!action.startsWith(_payloadPrefix)) return;
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(action.substring(_payloadPrefix.length));
      if (decoded is! Map<String, dynamic>) return;
      data = decoded;
    } catch (_) {
      return;
    }

    final type = data['t']?.toString() ?? '';
    final effectiveSender = callerUserId.isNotEmpty ? callerUserId : (data['uid']?.toString() ?? '');

    if (type == 'presence') {
      if (effectiveSender == myUserId || effectiveSender.isEmpty) return;
      final name = data['n']?.toString() ?? 'Participant';
      final lang = data['l']?.toString() ?? 'en-US';
      final muted = data['m'] == true;
      final speaking = data['sp'] == true;
      final hand = data['h'] == true;
      final cam = data['c'] != false;

      _participants[effectiveSender] = ConferenceParticipant(
        userId: effectiveSender,
        displayName: name,
        languageCode: lang,
        isMuted: muted,
        isSpeaking: speaking,
        isHandRaised: hand,
        isCameraOn: cam,
        isSelf: false,
      );
      notifyListeners();
      return;
    }

    if (type == 'mute_all' && effectiveSender != myUserId) {
      _isMuted = true;
      await stopLiveMicTranslation();
      final self = _participants[myUserId];
      if (self != null) {
        _participants[myUserId] = self.copyWith(isMuted: true, isSpeaking: false);
      }
      notifyListeners();
      return;
    }

    if (type == 'lower_hands') {
      _isHandRaised = false;
      for (final entry in _participants.entries.toList()) {
        _participants[entry.key] = entry.value.copyWith(isHandRaised: false);
      }
      notifyListeners();
      return;
    }

    if (type == 'lock') {
      _isRoomLocked = data['on'] == true;
      notifyListeners();
      return;
    }

    if (type == 'speech') {
      if (effectiveSender == myUserId) return;
      final speakerName = data['n']?.toString() ?? 'Speaker';
      final srcLang = data['l']?.toString() ?? 'bn-BD';
      final originalText = data['txt']?.toString().trim() ?? '';
      if (originalText.isEmpty) return;

      // Ensure speaker shows up in participant roster with their country flag & active speaking ring
      final existing = _participants[effectiveSender];
      if (existing == null && effectiveSender.isNotEmpty) {
        _participants[effectiveSender] = ConferenceParticipant(
          userId: effectiveSender,
          displayName: speakerName,
          languageCode: srcLang,
          isSpeaking: true,
        );
      } else if (existing != null) {
        _participants[effectiveSender] = existing.copyWith(
          displayName: speakerName,
          languageCode: srcLang,
          isSpeaking: true,
        );
      }
      notifyListeners();

      final targetLang = _myLanguage.code;
      String translated = originalText;
      if (_baseLang(srcLang) != _baseLang(targetLang)) {
        translated = (await api.translateText(
              originalText,
              sourceLanguage: srcLang,
              targetLanguage: targetLang,
            )) ??
            originalText;
      }

      if (_disposed) return;

      _captions.insert(
        0,
        ConferenceCaption(
          id: '${DateTime.now().microsecondsSinceEpoch}-$effectiveSender',
          senderUserId: effectiveSender,
          senderName: speakerName,
          sourceLanguage: srcLang,
          targetLanguage: targetLang,
          originalText: originalText,
          translatedText: translated,
          timestamp: DateTime.now(),
          isSelf: false,
        ),
      );
      if (_captions.length > 60) {
        _captions.removeRange(60, _captions.length);
      }
      notifyListeners();

      if (_autoSpeakTranslations && _isSpeakerOn && translated.trim().isNotEmpty) {
        final pitch = _voicePreset.isIdentity
            ? 1.0
            : (1.0 + _voicePreset.pitchSemitones * 0.05).clamp(0.55, 1.85);
        await PlatformAudioBridge.speakText(
          translated,
          langCode: targetLang,
          pitch: pitch,
          rate: _voicePreset.playbackRate,
        );
      }
    }
  }

  String _baseLang(String code) => code.split(RegExp(r'[-_]')).first.toLowerCase();

  Future<void> _broadcastPresence() async {
    await _sendJsonAction({
      't': 'presence',
      'uid': myUserId,
      'n': myDisplayName,
      'l': _myLanguage.code,
      'm': _isMuted,
      'sp': _isCapturingLiveSpeech,
      'h': _isHandRaised,
      'c': _isCameraOn,
    });
  }

  Future<void> _sendJsonAction(Map<String, dynamic> map) async {
    final conn = _connection;
    if (conn == null) return;
    try {
      await conn.invoke('MeetingAction', args: <Object>[
        roomGuid,
        '$_payloadPrefix${jsonEncode(map)}',
        '00000000-0000-0000-0000-000000000000',
      ]);
    } catch (e) {
      debugPrint('MeetingAction failed: $e');
    }
  }

  Map<String, dynamic>? _extractMap(List<Object?>? args) {
    if (args == null || args.isEmpty) return null;
    final first = args.first;
    if (first is Map<String, dynamic>) return first;
    if (first is Map) {
      return first.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    _clockTimer?.cancel();
    _micFlushTimer?.cancel();
    PlatformAudioBridge.stopWebSpeechRecognition();
    unawaited(PlatformAudioBridge.stopSpeaking());
    unawaited(_audioStreamSub?.cancel());
    unawaited(_recorder.dispose());
    final conn = _connection;
    if (conn != null) {
      unawaited(conn.invoke('LeaveMeeting', args: <Object>[roomGuid]).catchError((_) => null));
      unawaited(conn.stop().catchError((_) => null));
    }
    super.dispose();
  }
}
