import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:record/record.dart';
import 'package:signalr_netcore/signalr_client.dart' as signalr;

import '../api_client.dart';
import '../config.dart';
import '../models.dart';
import 'language_config.dart';
import 'platform_audio_bridge.dart';
import 'realtime_voice_changer_service.dart';
import 'webrtc_voice_helper.dart';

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
  bool _muteOriginalDuringTranslation = true;
  bool _isCapturingLiveSpeech = false;
  bool _webPcmAttached = false;
  int _inFlightWebPcm = 0;
  final List<String> _pendingWebPcmQueue = [];
  int _elapsedSeconds = 0;
  String _statusLabel = 'Connecting conference...';
  late SupportedLanguage _myLanguage;
  VoiceChangerPreset _voicePreset = RealtimeVoiceChangerService.presets.first;

  final Map<String, ConferenceParticipant> _participants = {};
  final List<ConferenceCaption> _captions = [];

  MediaStream? _localStream;
  MediaStream? _screenStream;
  RTCVideoRenderer? _localRenderer;
  final Map<String, RTCPeerConnection> _peerConnections = {};
  final Map<String, RTCVideoRenderer> _remoteRenderers = {};
  final Map<String, List<RTCIceCandidate>> _pendingIceCandidates = {};
  final Set<String> _creatingPeers = {};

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
  bool get muteOriginalDuringTranslation => _muteOriginalDuringTranslation;
  bool get isCapturingLiveSpeech => _isCapturingLiveSpeech;
  int get elapsedSeconds => _elapsedSeconds;
  String get statusLabel => _statusLabel;
  SupportedLanguage get myLanguage => _myLanguage;
  VoiceChangerPreset get voicePreset => _voicePreset;
  List<ConferenceParticipant> get participants => _participants.values.toList(growable: false);
  List<ConferenceCaption> get captions => List.unmodifiable(_captions);
  RTCVideoRenderer? rendererFor(String userId) =>
      userId == myUserId ? _localRenderer : _remoteRenderers[userId];
  List<RTCVideoRenderer> get remoteRenderers =>
      _remoteRenderers.values.toList(growable: false);
  bool get hasLocalMedia => _localStream != null;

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

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> connect() async {
    _clockTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      _elapsedSeconds += 1;
      _safeNotify();
    });

    if (token.isEmpty || token == 'demo-token-qa') {
      _connected = true;
      _statusLabel = 'Live Multi-Language Room (${_myLanguage.flagEmoji} ${_myLanguage.code})';
      _safeNotify();
      return;
    }

    try {
      await _initLocalWebRtcMedia();
      if (_disposed) return;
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
          unawaited(_ensurePeerConnection(joinedId, initiateIfSmaller: true));
        }
      });

      connection.on('ParticipantLeft', (args) {
        final payload = _extractMap(args);
        final leftId = (payload?['userId'] ?? payload?['UserId'])?.toString() ?? '';
        if (leftId.isNotEmpty && leftId != myUserId) {
          _participants.remove(leftId);
          unawaited(_closePeer(leftId));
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

      connection.on('MeetingLanguageUpdated', (args) {
        final payload = _extractMap(args);
        if (payload == null) return;
        final userId = (payload['userId'] ?? payload['UserId'])?.toString() ?? '';
        final lang = (payload['language'] ?? payload['Language'])?.toString() ?? '';
        if (userId.isNotEmpty && lang.isNotEmpty && userId.toLowerCase() != myUserId.toLowerCase()) {
          final key = _findParticipantKey(userId);
          final existing = _participants[key];
          if (existing != null) {
            _participants[key] = existing.copyWith(languageCode: lang);
          } else {
            _participants[key] = ConferenceParticipant(
              userId: key,
              displayName: 'Guest ${key.substring(0, key.length >= 4 ? 4 : key.length)}',
              languageCode: lang,
            );
          }
          _applyRemoteAudioRouting();
          notifyListeners();
        }
      });

      connection.on('RemoteLanguageUpdated', (args) {
        final payload = _extractMap(args);
        if (payload == null) return;
        final userId = (payload['userId'] ?? payload['UserId'])?.toString() ?? '';
        final lang = (payload['sourceLanguage'] ?? payload['SourceLanguage'] ?? payload['language'])?.toString() ?? '';
        if (userId.isNotEmpty && lang.isNotEmpty && userId.toLowerCase() != myUserId.toLowerCase()) {
          final key = _findParticipantKey(userId);
          final existing = _participants[key];
          if (existing != null) {
            _participants[key] = existing.copyWith(languageCode: lang);
          } else {
            _participants[key] = ConferenceParticipant(
              userId: key,
              displayName: 'Guest ${key.substring(0, key.length >= 4 ? 4 : key.length)}',
              languageCode: lang,
            );
          }
          _applyRemoteAudioRouting();
          notifyListeners();
        }
      });

      connection.onreconnected(({connectionId}) async {
        await _joinHubRoom(connection);
      });

      await connection.start();
      if (_disposed) {
        unawaited(connection.stop().catchError((_) {}));
        return;
      }
      _connection = connection;
      await _joinHubRoom(connection);
      if (_disposed) return;
      _connected = true;
      _statusLabel = 'Live Global Conference • ${_myLanguage.flagEmoji} ${_myLanguage.displayName}';
      _applyRemoteAudioRouting();
      _safeNotify();
      if (!_isMuted) {
        unawaited(startLiveMicTranslation());
      }
    } catch (e) {
      _connected = false;
      _statusLabel = 'Conference offline/local mode (${_myLanguage.flagEmoji} ${_myLanguage.code})';
      _safeNotify();
    }
  }

  Future<void> _initLocalWebRtcMedia() async {
    if (_disposed || _localStream != null) return;
    try {
      MediaStream stream;
      if (isVideoRoom) {
        try {
          stream = await navigator.mediaDevices.getUserMedia({
            'audio': true,
            'video': {'facingMode': 'user'},
          });
        } catch (_) {
          stream = await navigator.mediaDevices.getUserMedia({
            'audio': true,
            'video': false,
          });
        }
      } else {
        stream = await navigator.mediaDevices.getUserMedia({
          'audio': true,
          'video': false,
        });
      }

      if (_disposed) {
        for (final t in stream.getTracks()) {
          unawaited(t.stop().catchError((_) {}));
        }
        try {
          await stream.dispose();
        } catch (_) {}
        return;
      }

      _localStream = stream;
      _attachLocalVoicePipeline(stream);
      await WebRtcVoiceHelper.syncPeersAudioTracks(
        _peerConnections.values,
        _localStream,
        preset: _voicePreset,
        isMuted: _isMuted,
      );
      for (final track in stream.getVideoTracks()) {
        track.enabled = _isCameraOn;
      }

      if (isVideoRoom && stream.getVideoTracks().isNotEmpty) {
        final localRen = RTCVideoRenderer();
        await localRen.initialize();
        if (_disposed) {
          localRen.srcObject = null;
          unawaited(localRen.dispose().catchError((_) {}));
          return;
        }
        localRen.srcObject = stream;
        _localRenderer = localRen;
      }
      _safeNotify();
    } catch (e) {
      debugPrint('Group WebRTC local media unavailable: $e');
    }
  }

  Future<void> _joinHubRoom(signalr.HubConnection connection) async {
    try {
      await connection.invoke('JoinMeeting', args: [roomGuid]);
      await _broadcastPresence();
    } catch (_) {}
  }

  bool get _hasDifferentLanguageParticipant => _participants.values.any(
        (p) =>
            !p.isSelf &&
            p.userId.toLowerCase() != myUserId.toLowerCase() &&
            _baseLang(p.languageCode) != _baseLang(_myLanguage.code),
      );

  String _findParticipantKey(String uid) {
    final lower = uid.toLowerCase();
    for (final k in _participants.keys) {
      if (k.toLowerCase() == lower) return k;
    }
    return uid;
  }

  void _applyRemoteAudioRouting() {
    final muteRaw = !_isSpeakerOn ||
        (_muteOriginalDuringTranslation && _autoSpeakTranslations && _hasDifferentLanguageParticipant);
    PlatformAudioBridge.setWebRemoteAudioMuted(muteRaw);
    for (final renderer in _remoteRenderers.values) {
      final stream = renderer.srcObject;
      if (stream != null) {
        for (final track in stream.getAudioTracks()) {
          track.enabled = !muteRaw;
        }
      }
    }
  }

  void _attachLocalVoicePipeline(MediaStream? stream) {
    if (stream == null) return;
    _webPcmAttached = WebRtcVoiceHelper.attachAndApplyPreset(
      stream,
      _voicePreset,
      onPcm16Base64: _onWebPcmCaptured,
    );
  }

  void _onWebPcmCaptured(String pcm16Base64) {
    if (_disposed || !_isCapturingLiveSpeech || _isMuted || pcm16Base64.isEmpty) return;
    if (_pendingWebPcmQueue.length >= 2) {
      _pendingWebPcmQueue.removeAt(0);
    }
    _pendingWebPcmQueue.add(pcm16Base64);
    _drainWebPcmQueue();
  }

  void _drainWebPcmQueue() {
    if (_disposed || _inFlightWebPcm >= 1 || _pendingWebPcmQueue.isEmpty) return;
    if (token.isEmpty || token == 'demo-token-qa') {
      _pendingWebPcmQueue.clear();
      return;
    }
    final pcmBase64 = _pendingWebPcmQueue.removeAt(0);
    _inFlightWebPcm++;
    _sequence += 1;
    final seq = _sequence;
    final langAtCapture = _myLanguage.code;

    unawaited(
      api
          .testSpeechTranslationPipeline(
            token: token,
            callSessionId: roomGuid,
            senderUserId: myUserId,
            sourceLanguage: langAtCapture,
            targetLanguage: langAtCapture,
            audioBase64: pcmBase64,
            sequence: seq,
            audioFormat: 'pcm16',
          )
          .then((result) async {
            if (_disposed) return;
            final recognized = result?['recognizedText']?.toString().trim() ?? '';
            if (recognized.isNotEmpty) {
              await speakAndBroadcast(recognized);
            }
          })
          .catchError((_) {})
          .whenComplete(() {
            _inFlightWebPcm = (_inFlightWebPcm - 1).clamp(0, 10);
            _drainWebPcmQueue();
          }),
    );
  }

  Future<void> setMyLanguage(SupportedLanguage lang) async {
    _myLanguage = lang;
    _pendingWebPcmQueue.clear();
    final self = _participants[myUserId];
    if (self != null) {
      _participants[myUserId] = self.copyWith(languageCode: lang.code);
    }
    _statusLabel = 'Listening & Speaking in ${lang.flagEmoji} ${lang.displayName}';
    _applyRemoteAudioRouting();
    unawaited(PlatformAudioBridge.stopSpeaking());
    notifyListeners();
    await _broadcastPresence();

    if (_connection != null && _connection!.state == signalr.HubConnectionState.Connected) {
      try {
        await _connection!.invoke('UpdateMeetingLanguage', args: <Object>[roomGuid, lang.code]);
      } catch (_) {}
    }

    if (_isCapturingLiveSpeech && kIsWeb && !_webPcmAttached) {
      PlatformAudioBridge.stopWebSpeechRecognition();
      _startWebRecognition();
    }

    // Re-translate the most recent incoming remote caption into the newly chosen language
    final latestRemoteIdx = _captions.indexWhere((c) => !c.isSelf && c.originalText.trim().isNotEmpty);
    if (latestRemoteIdx != -1) {
      final latest = _captions[latestRemoteIdx];
      if (_baseLang(latest.sourceLanguage) != _baseLang(lang.code)) {
        try {
          final retranslated = await api.translateText(
            latest.originalText,
            sourceLanguage: latest.sourceLanguage,
            targetLanguage: lang.code,
          );
          if (!_disposed && retranslated != null && retranslated.trim().isNotEmpty) {
            _captions[latestRemoteIdx] = ConferenceCaption(
              id: latest.id,
              senderUserId: latest.senderUserId,
              senderName: latest.senderName,
              sourceLanguage: latest.sourceLanguage,
              targetLanguage: lang.code,
              originalText: latest.originalText,
              translatedText: retranslated.trim(),
              timestamp: latest.timestamp,
              isSelf: false,
            );
            notifyListeners();
          }
        } catch (_) {}
      }
    }
  }

  Future<void> setVoicePreset(VoiceChangerPreset preset) async {
    _voicePreset = preset;
    _attachLocalVoicePipeline(_localStream);
    await WebRtcVoiceHelper.syncPeersAudioTracks(
      _peerConnections.values,
      _localStream,
      preset: preset,
      isMuted: _isMuted,
    );
    notifyListeners();
    await _broadcastPresence();
  }

  void toggleMuteOriginalDuringTranslation() {
    _muteOriginalDuringTranslation = !_muteOriginalDuringTranslation;
    _applyRemoteAudioRouting();
    notifyListeners();
  }

  void toggleAutoSpeakTranslations() {
    _autoSpeakTranslations = !_autoSpeakTranslations;
    if (!_autoSpeakTranslations) {
      unawaited(PlatformAudioBridge.stopSpeaking());
    }
    _applyRemoteAudioRouting();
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
    await WebRtcVoiceHelper.syncPeersAudioTracks(
      _peerConnections.values,
      _localStream,
      preset: _voicePreset,
      isMuted: _isMuted,
    );
    notifyListeners();
    await _broadcastPresence();
  }

  void toggleSpeaker() {
    _isSpeakerOn = !_isSpeakerOn;
    _applyRemoteAudioRouting();
    PlatformAudioBridge.ensureWebRemoteAudioPlaying();
    if (!_isSpeakerOn) {
      unawaited(PlatformAudioBridge.stopSpeaking());
    }
    notifyListeners();
  }

  Future<void> toggleCamera() async {
    _isCameraOn = !_isCameraOn;
    for (final track in _localStream?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
      track.enabled = _isCameraOn;
    }
    final self = _participants[myUserId];
    if (self != null) {
      _participants[myUserId] = self.copyWith(isCameraOn: _isCameraOn);
    }
    notifyListeners();
    await _broadcastPresence();
  }

  Future<void> toggleScreenShare() async {
    if (!_isScreenSharing) {
      try {
        final displayStream = await navigator.mediaDevices.getDisplayMedia({
          'video': true,
          'audio': false,
        });
        final screenTracks = displayStream.getVideoTracks();
        if (screenTracks.isEmpty) {
          displayStream.getTracks().forEach((t) => t.stop());
          _statusLabel = 'No screen video track available.';
          notifyListeners();
          return;
        }
        final screenTrack = screenTracks.first;
        _screenStream = displayStream;
        _localRenderer?.srcObject = displayStream;

        for (final peer in _peerConnections.values) {
          final senders = await peer.getSenders();
          RTCRtpSender? videoSender;
          for (final s in senders) {
            if (s.track?.kind == 'video') {
              videoSender = s;
              break;
            }
          }
          if (videoSender != null) {
            await videoSender.replaceTrack(screenTrack);
          } else {
            await peer.addTrack(screenTrack, displayStream);
          }
        }

        screenTrack.onEnded = () {
          if (_isScreenSharing && !_disposed) {
            unawaited(toggleScreenShare());
          }
        };

        _isScreenSharing = true;
        _statusLabel = 'Screen sharing active';
        notifyListeners();
        await _sendJsonAction({'t': 'screen', 'n': myDisplayName, 'on': true});
      } catch (e) {
        debugPrint('Screen share error: $e');
        _isScreenSharing = false;
        _statusLabel = 'Screen share is unavailable or permission was denied.';
        notifyListeners();
      }
      return;
    }

    // Stop screen sharing and restore camera track
    final oldScreen = _screenStream;
    _screenStream = null;
    if (oldScreen != null) {
      for (final t in oldScreen.getTracks()) {
        try {
          t.stop();
        } catch (_) {}
      }
      try {
        await oldScreen.dispose();
      } catch (_) {}
    }

    _localRenderer?.srcObject = _localStream;
    final camTrack = _localStream?.getVideoTracks().isNotEmpty == true
        ? _localStream!.getVideoTracks().first
        : null;
    for (final peer in _peerConnections.values) {
      try {
        final senders = await peer.getSenders();
        for (final s in senders) {
          if (s.track?.kind == 'video') {
            await s.replaceTrack(camTrack);
          }
        }
      } catch (_) {}
    }

    _isScreenSharing = false;
    _statusLabel = 'Screen sharing stopped';
    notifyListeners();
    await _sendJsonAction({'t': 'screen', 'n': myDisplayName, 'on': false});
  }

  Future<bool> inviteUserToRoom(AppUser user) async {
    if (_disposed) return false;
    try {
      if (_connection == null) {
        await connect();
      } else if (_connection!.state != signalr.HubConnectionState.Connected) {
        await _connection!.start();
      }
    } catch (e) {
      debugPrint('Invite reconnect notice: $e');
    }

    final conn = _connection;
    if (conn == null || conn.state != signalr.HubConnectionState.Connected) {
      return false;
    }

    final invitePayload =
        'skayhigh_invite:${jsonEncode({
          'roomId': roomGuid,
          'roomName': roomName,
          'isVideo': isVideoRoom,
          'callerName': myDisplayName,
        })}';

    bool actionSent = false;
    try {
      if (_uuidRegex.hasMatch(user.id)) {
        await conn.invoke(
          'MeetingAction',
          args: [roomGuid, invitePayload, user.id],
        );
        actionSent = true;
      }
    } catch (e) {
      debugPrint('Invite MeetingAction notice: $e');
    }

    // Best-effort chat notice so missed invites also leave a room code in chat.
    try {
      await conn.invoke(
        'SendChatMessage',
        args: [
          {
            'recipientUserId': user.id,
            'message':
                '📞 $myDisplayName invited you to join ${isVideoRoom ? "Group Video" : "Group Voice"} Call: "$roomName" (Room ID: $roomGuid)',
            'messageType': 'Text',
          },
        ],
      );
      if (!actionSent) {
        actionSent = true;
      }
    } catch (e) {
      debugPrint('Invite chat notice: $e');
    }

    return actionSent;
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

    if (kIsWeb) {
      if (_localStream != null && !_webPcmAttached) {
        _attachLocalVoicePipeline(_localStream);
      }
      if (_webPcmAttached) {
        _statusLabel = 'Live AI Voice Active • ${_myLanguage.flagEmoji} ${_myLanguage.displayName}';
        notifyListeners();
        return;
      }
      if (_startWebRecognition()) {
        return;
      }
    }

    // Native / non-WebAudio fallback: record PCM16 stream & send via test-pipeline STT with low latency
    try {
      final hasPerm = await _recorder.hasPermission();
      if (_disposed) return;
      if (!hasPerm) {
        _statusLabel = 'Mic permission needed — you can also type below to translate & speak live';
        _isCapturingLiveSpeech = false;
        final self = _participants[myUserId];
        if (self != null) {
          _participants[myUserId] = self.copyWith(isSpeaking: false);
        }
        _safeNotify();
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
        if (_pcmBuffer.length >= 24000) {
          unawaited(_flushPcmToSpeech());
        }
      });

      _micFlushTimer?.cancel();
      _micFlushTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) {
        if (_pcmBuffer.length >= 9600) {
          unawaited(_flushPcmToSpeech());
        }
      });
    } catch (_) {
      _statusLabel = 'Live mic stream unavailable — use quick speech bar below';
      _isCapturingLiveSpeech = false;
      final self = _participants[myUserId];
      if (self != null) {
        _participants[myUserId] = self.copyWith(isSpeaking: false);
      }
      _safeNotify();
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
    if (_disposed || _pcmBuffer.isEmpty || token.isEmpty || token == 'demo-token-qa') {
      _pcmBuffer.clear();
      return;
    }
    final bytes = Uint8List.fromList(_pcmBuffer);
    _pcmBuffer.clear();
    _sequence += 1;

    try {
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

      if (_disposed) return;
      final recognized = result?['recognizedText']?.toString().trim() ?? '';
      if (recognized.isNotEmpty) {
        await speakAndBroadcast(recognized);
      }
    } catch (_) {}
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
      'vp': _voicePreset.id,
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
    final targetId = data['to']?.toString() ?? '';
    if (targetId.isNotEmpty && targetId != myUserId) return;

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
      _applyRemoteAudioRouting();
      notifyListeners();
      unawaited(_ensurePeerConnection(effectiveSender, initiateIfSmaller: true));
      return;
    }

    if (type == 'rtc_offer') {
      await _handleRtcOffer(effectiveSender, data);
      return;
    }

    if (type == 'rtc_answer') {
      await _handleRtcAnswer(effectiveSender, data);
      return;
    }

    if (type == 'rtc_ice') {
      await _handleRtcIce(effectiveSender, data);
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
      _applyRemoteAudioRouting();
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
        final speakerPresetId = data['vp']?.toString();
        final speakerPreset = (speakerPresetId != null && speakerPresetId.isNotEmpty)
            ? RealtimeVoiceChangerService.byId(speakerPresetId)
            : RealtimeVoiceChangerService.presets.first;
        final pitch = speakerPreset.isIdentity
            ? 1.0
            : (1.0 + speakerPreset.pitchSemitones * 0.05).clamp(0.55, 1.85);
        await PlatformAudioBridge.speakText(
          translated,
          langCode: targetLang,
          pitch: pitch,
          rate: speakerPreset.playbackRate,
        );
      }
    }
  }

  String _baseLang(String code) => code.split(RegExp(r'[-_]')).first.toLowerCase();

  bool _shouldInitiateOffer(String peerId) => myUserId.compareTo(peerId) < 0;

  Future<void> _ensurePeerConnection(String peerId, {required bool initiateIfSmaller}) async {
    if (_disposed || peerId.isEmpty || peerId == myUserId || _connection == null) return;
    if (_peerConnections.containsKey(peerId) || _creatingPeers.contains(peerId)) return;
    if (initiateIfSmaller && !_shouldInitiateOffer(peerId)) return;

    await _initLocalWebRtcMedia();
    final peer = await _createPeerConnectionFor(peerId);
    if (peer == null || !initiateIfSmaller || !_shouldInitiateOffer(peerId)) return;

    try {
      final offer = await peer.createOffer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': isVideoRoom,
      });
      await peer.setLocalDescription(offer);
      await WebRtcVoiceHelper.syncPeersAudioTracks(
        [peer],
        _localStream,
        preset: _voicePreset,
        isMuted: _isMuted,
      );
      await _sendJsonAction(
        {
          't': 'rtc_offer',
          'to': peerId,
          'sdp': offer.sdp,
          'sdpType': offer.type,
        },
        targetUserId: peerId,
      );
    } catch (e) {
      debugPrint('Group WebRTC offer error ($peerId): $e');
    }
  }

  Future<RTCPeerConnection?> _createPeerConnectionFor(String peerId) async {
    if (_peerConnections.containsKey(peerId)) return _peerConnections[peerId];
    if (_creatingPeers.contains(peerId) || _disposed) return null;
    _creatingPeers.add(peerId);
    try {
      final peer = await createPeerConnection(WebRtcVoiceHelper.standardIceConfig);
      if (_disposed) {
        await peer.close();
        await peer.dispose();
        return null;
      }

      if (_localStream != null) {
        _attachLocalVoicePipeline(_localStream);
        for (final track in _localStream!.getTracks()) {
          await peer.addTrack(track, _localStream!);
        }
        await WebRtcVoiceHelper.syncPeersAudioTracks(
          [peer],
          _localStream,
          preset: _voicePreset,
          isMuted: _isMuted,
        );
      }

      peer.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate == null || candidate.candidate!.isEmpty) return;
        unawaited(_sendJsonAction(
          {
            't': 'rtc_ice',
            'to': peerId,
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          },
          targetUserId: peerId,
        ));
      };

      peer.onTrack = (RTCTrackEvent event) {
        if (event.streams.isNotEmpty) {
          unawaited(_attachRemoteStream(peerId, event.streams.first));
        }
      };

      peer.onAddStream = (MediaStream stream) {
        unawaited(_attachRemoteStream(peerId, stream));
      };

      _peerConnections[peerId] = peer;
      return peer;
    } catch (e) {
      debugPrint('Group createPeerConnection failed ($peerId): $e');
      return null;
    } finally {
      _creatingPeers.remove(peerId);
    }
  }

  Future<void> _attachRemoteStream(String peerId, MediaStream stream) async {
    if (_disposed) return;
    try {
      var renderer = _remoteRenderers[peerId];
      if (renderer == null) {
        renderer = RTCVideoRenderer();
        await renderer.initialize();
        if (_disposed) {
          await renderer.dispose();
          return;
        }
        _remoteRenderers[peerId] = renderer;
      }
      renderer.srcObject = stream;
      _applyRemoteAudioRouting();
      PlatformAudioBridge.ensureWebRemoteAudioPlaying();
      notifyListeners();
    } catch (e) {
      debugPrint('Group attachRemoteStream failed ($peerId): $e');
    }
  }

  Future<void> _handleRtcOffer(String peerId, Map<String, dynamic> data) async {
    if (peerId.isEmpty || peerId == myUserId || _disposed) return;
    final sdp = data['sdp']?.toString();
    final sdpType = data['sdpType']?.toString() ?? 'offer';
    if (sdp == null || sdp.isEmpty) return;

    await _initLocalWebRtcMedia();
    final peer = await _createPeerConnectionFor(peerId);
    if (peer == null) return;

    try {
      await peer.setRemoteDescription(RTCSessionDescription(sdp, sdpType));
      await _flushPendingIce(peerId, peer);
      final answer = await peer.createAnswer();
      await peer.setLocalDescription(answer);
      await WebRtcVoiceHelper.syncPeersAudioTracks(
        [peer],
        _localStream,
        preset: _voicePreset,
        isMuted: _isMuted,
      );
      await _sendJsonAction(
        {
          't': 'rtc_answer',
          'to': peerId,
          'sdp': answer.sdp,
          'sdpType': answer.type,
        },
        targetUserId: peerId,
      );
    } catch (e) {
      debugPrint('Group handleRtcOffer error ($peerId): $e');
    }
  }

  Future<void> _handleRtcAnswer(String peerId, Map<String, dynamic> data) async {
    final peer = _peerConnections[peerId];
    if (peer == null || _disposed) return;
    final sdp = data['sdp']?.toString();
    final sdpType = data['sdpType']?.toString() ?? 'answer';
    if (sdp == null || sdp.isEmpty) return;
    try {
      await peer.setRemoteDescription(RTCSessionDescription(sdp, sdpType));
      await _flushPendingIce(peerId, peer);
    } catch (e) {
      debugPrint('Group handleRtcAnswer error ($peerId): $e');
    }
  }

  Future<void> _handleRtcIce(String peerId, Map<String, dynamic> data) async {
    final candidateStr = data['candidate']?.toString();
    if (candidateStr == null || candidateStr.isEmpty) return;
    final candidate = RTCIceCandidate(
      candidateStr,
      data['sdpMid']?.toString(),
      data['sdpMLineIndex'] is int
          ? data['sdpMLineIndex'] as int
          : int.tryParse(data['sdpMLineIndex']?.toString() ?? ''),
    );
    final peer = _peerConnections[peerId];
    if (peer == null) {
      _pendingIceCandidates.putIfAbsent(peerId, () => <RTCIceCandidate>[]).add(candidate);
      return;
    }
    try {
      await peer.addCandidate(candidate);
    } catch (_) {
      _pendingIceCandidates.putIfAbsent(peerId, () => <RTCIceCandidate>[]).add(candidate);
    }
  }

  Future<void> _flushPendingIce(String peerId, RTCPeerConnection peer) async {
    final queued = _pendingIceCandidates.remove(peerId);
    if (queued == null || queued.isEmpty) return;
    for (final ice in queued) {
      try {
        await peer.addCandidate(ice);
      } catch (_) {}
    }
  }

  Future<void> _closePeer(String peerId) async {
    _pendingIceCandidates.remove(peerId);
    final peer = _peerConnections.remove(peerId);
    if (peer != null) {
      try {
        await peer.close();
        await peer.dispose();
      } catch (_) {}
    }
    final ren = _remoteRenderers.remove(peerId);
    if (ren != null) {
      try {
        ren.srcObject = null;
        await ren.dispose();
      } catch (_) {}
    }
  }

  Future<void> _broadcastPresence() async {
    await _sendJsonAction({
      't': 'presence',
      'uid': myUserId,
      'n': myDisplayName,
      'l': _myLanguage.code,
      'vp': _voicePreset.id,
      'm': _isMuted,
      'sp': _isCapturingLiveSpeech,
      'h': _isHandRaised,
      'c': _isCameraOn,
    });
  }

  Future<void> _sendJsonAction(Map<String, dynamic> map, {String? targetUserId}) async {
    final conn = _connection;
    if (conn == null) return;
    try {
      final recipient = (targetUserId != null && _uuidRegex.hasMatch(targetUserId))
          ? targetUserId
          : '00000000-0000-0000-0000-000000000000';
      await conn.invoke('MeetingAction', args: <Object>[
        roomGuid,
        '$_payloadPrefix${jsonEncode(map)}',
        recipient,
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
    PlatformAudioBridge.detachWebVoiceChanger();
    unawaited(PlatformAudioBridge.stopSpeaking().catchError((_) {}));
    final audioSub = _audioStreamSub;
    _audioStreamSub = null;
    if (audioSub != null) {
      unawaited(audioSub.cancel().catchError((_) {}));
    }
    try {
      unawaited(_recorder.dispose().catchError((_) {}));
    } catch (_) {}
    for (final peerId in _peerConnections.keys.toList()) {
      unawaited(_closePeer(peerId));
    }
    final localRen = _localRenderer;
    _localRenderer = null;
    if (localRen != null) {
      localRen.srcObject = null;
      unawaited(localRen.dispose().catchError((_) {}));
    }
    final stream = _localStream;
    _localStream = null;
    final screen = _screenStream;
    _screenStream = null;
    for (final track in screen?.getTracks() ?? const <MediaStreamTrack>[]) {
      try {
        unawaited(track.stop().catchError((_) {}));
      } catch (_) {}
    }
    if (screen != null) {
      unawaited(screen.dispose().catchError((_) {}));
    }
    if (stream != null) {
      for (final track in stream.getTracks()) {
        try {
          unawaited(track.stop().catchError((_) {}));
        } catch (_) {}
      }
      unawaited(stream.dispose().catchError((_) {}));
    }
    final conn = _connection;
    _connection = null;
    if (conn != null) {
      unawaited(conn.invoke('LeaveMeeting', args: <Object>[roomGuid]).catchError((_) => null));
      unawaited(conn.stop().catchError((_) => null));
    }
    super.dispose();
  }
}
