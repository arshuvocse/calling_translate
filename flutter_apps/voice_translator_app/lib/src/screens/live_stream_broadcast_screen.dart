import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:signalr_netcore/signalr_client.dart' as signalr;

import '../api_client.dart';
import '../app_state.dart';
import '../config.dart';
import '../models.dart';
import '../services/audio_playback_queue.dart';
import '../services/client_vad.dart';
import '../services/language_config.dart';
import '../services/live_tv_conference_service.dart';
import '../services/realtime_voice_changer_service.dart';
import '../widgets/region_language_selector_dialog.dart';
import '../widgets/voice_changer_sheet.dart';

class LiveStreamBroadcastScreen extends StatefulWidget {
  final String title;
  final String? channelId;

  const LiveStreamBroadcastScreen({
    super.key,
    required this.title,
    this.channelId,
  });

  @override
  State<LiveStreamBroadcastScreen> createState() =>
      _LiveStreamBroadcastScreenState();
}

class _LiveStreamBroadcastScreenState extends State<LiveStreamBroadcastScreen> {
  final ApiClient _api = ApiClient();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _chatController = TextEditingController();
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlaybackQueue _playbackQueue = AudioPlaybackQueue();
  final ClientVad _vad = ClientVad(energyThreshold: 0.012);

  MediaStream? _localStream;
  signalr.HubConnection? _hub;
  Timer? _durationTimer;
  Timer? _giftBannerTimer;
  StreamSubscription<Uint8List>? _audioSub;

  bool _isCameraReady = false;
  bool _isStartingLive = false;
  bool _isLive = false;
  bool _isMuted = false;
  bool _isCameraOff = false;
  bool _isFrontCamera = true;
  bool _isAiTranslationEnabled = false;
  String? _cameraError;
  String? _hubError;

  int _viewerCount = 0;
  int _likesCount = 0;
  int _earnedStars = 0;
  int _liveDurationSeconds = 0;

  String _speakingLanguage = 'bn-BD';
  String _translateTargetLanguage = 'en-US';
  String _liveSubtitlePreview = '';
  VoiceChangerPreset _voicePreset = RealtimeVoiceChangerService.presets.first;

  LiveStreamModel? _liveStream;
  LiveChatMessageModel? _pinnedComment;
  Map<String, dynamic>? _activeGiftBanner;
  final List<LiveChatMessageModel> _chatMessages = [];
  final List<String> _recentReactions = [];
  final List<Map<String, dynamic>> _activeGuests = [];
  final List<Map<String, dynamic>> _pendingGuestRequests = [];
  LiveTvConferenceService? _tvConf;

  void _acceptGuest(String guestUserId) {
    if (_liveStream == null || _hub == null) return;
    try {
      _hub!.invoke('AcceptLiveGuest', args: <Object>[_liveStream!.id, guestUserId]);
      setState(() {
        _pendingGuestRequests.removeWhere((r) => r['viewerId'] == guestUserId);
      });
    } catch (_) {}
  }

  void _removeGuest(String guestUserId) {
    if (_liveStream == null || _hub == null) return;
    try {
      _hub!.invoke('RemoveLiveGuest', args: <Object>[_liveStream!.id, guestUserId]);
      setState(() {
        _activeGuests.removeWhere((g) => g['guestUserId'] == guestUserId);
      });
    } catch (_) {}
  }

  void _showAddGuestSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.group_add_rounded, color: Color(0xFF38BDF8), size: 24),
                        SizedBox(width: 8),
                        Text(
                          'Live Co-Host & Guests',
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white60),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_pendingGuestRequests.isNotEmpty) ...[
                  const Text('Incoming Requests to Join Live', style: TextStyle(color: Color(0xFFFBBF24), fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ..._pendingGuestRequests.map((req) {
                    final uid = req['viewerId']?.toString() ?? '';
                    final name = req['viewerName']?.toString() ?? 'Viewer';
                    final avatar = req['viewerAvatar']?.toString() ?? '';
                    return Card(
                      color: const Color(0xFF1E293B),
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null, child: avatar.isEmpty ? const Icon(Icons.person) : null),
                        title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: const Text('Requested to co-host live stream', style: TextStyle(color: Colors.white54, fontSize: 11)),
                        trailing: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                          onPressed: () {
                            _acceptGuest(uid);
                            setModalState(() {});
                            Navigator.pop(ctx);
                          },
                          child: const Text('Accept'),
                        ),
                      ),
                    );
                  }),
                  const Divider(color: Colors.white12, height: 24),
                ],
                const SizedBox(height: 8),
                const Text('Invite Online Friend to Co-Host (Up to 3 Guests)', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 12.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Builder(builder: (_) {
                  final friends = Provider.of<AppState>(context, listen: false).users.take(5).toList();
                  if (friends.isEmpty) {
                    return const Text('Viewers can tap "+ Join" or invite any friend.', style: TextStyle(color: Colors.white38, fontSize: 11.5));
                  }
                  return Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: friends.map((u) => ActionChip(
                      backgroundColor: const Color(0xFF1E293B),
                      avatar: const Icon(Icons.person_add_alt_1, size: 15, color: Color(0xFF38BDF8)),
                      label: Text('Invite ${u.displayName}', style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                      onPressed: () {
                        if (_liveStream != null && _hub != null) {
                          _hub!.invoke('InviteLiveGuest', args: <Object>[_liveStream!.id, u.id, u.displayName]);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Invited ${u.displayName} to join live TV!')),
                          );
                        }
                      },
                    )).toList(),
                  );
                }),
                const SizedBox(height: 12),
                const Text('Active Co-Hosts', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (_activeGuests.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Text('No other co-hosts currently in this live stream.', style: TextStyle(color: Colors.white38, fontSize: 12)),
                    ),
                  )
                else
                  ..._activeGuests.map((g) {
                    final gid = g['guestUserId']?.toString() ?? '';
                    final name = g['guestName']?.toString() ?? 'Co-Host';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(backgroundColor: Color(0xFF38BDF8), child: Icon(Icons.person, color: Colors.white)),
                      title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Color(0xFFEF4444)),
                        onPressed: () {
                          _removeGuest(gid);
                          setModalState(() {});
                        },
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.title.trim().isNotEmpty
        ? widget.title.trim()
        : 'Live Broadcast';
    final appState = Provider.of<AppState>(context, listen: false);
    final user = appState.currentUser;
    if (user != null) {
      if (user.preferredSourceLanguage.isNotEmpty) {
        _speakingLanguage =
            LanguageConfig.resolve(user.preferredSourceLanguage).code;
      }
      if (user.preferredTargetLanguage.isNotEmpty) {
        _translateTargetLanguage =
            LanguageConfig.resolve(user.preferredTargetLanguage).code;
      }
    }
    _initCamera();
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _giftBannerTimer?.cancel();
    _audioSub?.cancel();
    _tvConf?.dispose();
    _recorder.dispose();
    _playbackQueue.dispose();
    _leaveHub();
    _closeCamera();
    _titleController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      await _localRenderer.initialize();
      if (!kIsWeb) {
        try {
          await [Permission.camera, Permission.microphone].request();
        } catch (_) {}
      }

      final stream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {
          'facingMode': _isFrontCamera ? 'user' : 'environment',
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
        },
      });
      _localStream = stream;
      _localRenderer.srcObject = stream;
      if (mounted) {
        setState(() {
          _isCameraReady = true;
          _cameraError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCameraReady = false;
          _cameraError =
              'Camera preview unavailable. Grant camera/mic permissions or check hardware ($e).';
        });
      }
    }
  }

  Future<void> _closeCamera() async {
    try {
      _localStream?.getTracks().forEach((t) => t.stop());
      await _localStream?.dispose();
      _localStream = null;
      await _localRenderer.dispose();
    } catch (_) {}
  }

  Future<void> _flipCamera() async {
    setState(() => _isFrontCamera = !_isFrontCamera);
    final tracks = _localStream?.getVideoTracks() ?? const [];
    if (!kIsWeb && tracks.isNotEmpty) {
      try {
        await Helper.switchCamera(tracks.first);
        return;
      } catch (_) {}
    }
    _localStream?.getTracks().forEach((t) => t.stop());
    await _initCamera();
  }

  void _toggleMute() {
    final nextMuted = !_isMuted;
    for (final t in _localStream?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !nextMuted;
    }
    setState(() => _isMuted = nextMuted);
  }

  void _toggleCameraOff() {
    final nextOff = !_isCameraOff;
    for (final t in _localStream?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !nextOff;
    }
    setState(() => _isCameraOff = nextOff);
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

  Future<void> _toggleAiLiveTranslation() async {
    final nextEnabled = !_isAiTranslationEnabled;
    if (!nextEnabled) {
      await _audioSub?.cancel();
      _audioSub = null;
      try {
        await _recorder.stop();
      } catch (_) {}
      if (mounted) {
        setState(() => _isAiTranslationEnabled = false);
      }
      return;
    }

    setState(() => _isAiTranslationEnabled = true);
    try {
      final hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        if (mounted) {
          setState(() {
            _isAiTranslationEnabled = false;
            _liveSubtitlePreview = 'Mic permission required for AI captions.';
          });
        }
        return;
      }

      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      final buffer = BytesBuilder(copy: false);
      _audioSub = stream.listen((bytes) async {
        if (_isMuted || !_isAiTranslationEnabled) return;
        buffer.add(bytes);
        // 1.5s frames (16000 * 2 * 1.5 = 48000 bytes)
        if (buffer.length >= 48000) {
          final raw = buffer.takeBytes();
          if (_vad.calculateRms(raw) < 0.008) return;
          final transformed = RealtimeVoiceChangerService.transformPcm16(
            raw,
            _voicePreset,
            sampleRate: 16000,
          );
          if (!mounted) return;
          final appState = Provider.of<AppState>(context, listen: false);
          final token = appState.currentUser?.token;
          final userId = appState.currentUser?.userId;
          final streamId = _liveStream?.id;
          if (token != null && userId != null && streamId != null) {
            final res = await _api.testSpeechTranslationPipeline(
              token: token,
              callSessionId: streamId,
              senderUserId: userId,
              sourceLanguage: _speakingLanguage,
              targetLanguage: _translateTargetLanguage,
              audioBase64: base64Encode(transformed),
            );
            final translated =
                (res?['translatedText'] ?? res?['TranslatedText'] ?? '')
                    .toString()
                    .trim();
            if (translated.isNotEmpty && mounted) {
              setState(() => _liveSubtitlePreview = translated);
            }
          }
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAiTranslationEnabled = false;
          _liveSubtitlePreview =
              'Live AI PCM captions unavailable on this device/browser.';
        });
      }
    }
  }

  Future<void> _startLive() async {
    if (_isStartingLive) return;
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in before starting a live broadcast.'),
        ),
      );
      return;
    }

    setState(() {
      _isStartingLive = true;
      _hubError = null;
    });

    final streamTitle = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : 'Live Broadcast';

    final stream = await _api.startLiveStream(
      token,
      title: streamTitle,
      channelId: widget.channelId,
      speakingLanguage: _speakingLanguage,
    );

    if (!mounted) return;
    if (stream == null) {
      setState(() {
        _isStartingLive = false;
        _hubError = 'Failed to create live broadcast session on server.';
      });
      return;
    }

    setState(() {
      _liveStream = stream;
      _isLive = true;
      _isStartingLive = false;
      _viewerCount = stream.viewersCount;
      _likesCount = stream.likesCount;
      _liveDurationSeconds = 0;
    });

    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _isLive) {
        setState(() => _liveDurationSeconds++);
      }
    });

    await _connectLiveHub(token, stream.id);
    final existingChats = await _api.fetchLiveStreamChats(stream.id);
    if (mounted && existingChats.isNotEmpty) {
      setState(() {
        _chatMessages.addAll(existingChats);
      });
    }
  }

  Future<void> _connectLiveHub(String token, String streamId) async {
    try {
      final conn = signalr.HubConnectionBuilder()
          .withUrl(
            AppConfig.hub('/hubs/calls'),
            options: signalr.HttpConnectionOptions(
              accessTokenFactory: () async => token,
            ),
          )
          .withAutomaticReconnect()
          .build();

      conn.on('LiveViewerCountUpdated', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final count =
              int.tryParse((raw['viewerCount'] ?? raw['ViewerCount'] ?? '').toString());
          if (count != null) {
            setState(() => _viewerCount = count);
          }
        }
      });

      conn.on('LiveCommentReceived', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final msgId = (raw['id'] ?? raw['Id'] ?? '').toString();
          final messageText = (raw['message'] ?? raw['Message'] ?? '').toString();
          if (messageText.isEmpty) return;

          final senderId =
              (raw['senderId'] ?? raw['SenderId'] ?? raw['userId'] ?? raw['UserId'] ?? '')
                  .toString();
          final senderName = (raw['senderName'] ??
                  raw['SenderName'] ??
                  raw['userName'] ??
                  raw['UserName'] ??
                  'Viewer')
              .toString();
          final senderAvatar = (raw['senderAvatar'] ??
                  raw['SenderAvatar'] ??
                  raw['userAvatar'] ??
                  raw['UserAvatar'] ??
                  'https://i.pravatar.cc/150?u=$msgId')
              .toString();

          final alreadyExists = _chatMessages.any(
            (m) =>
                (msgId.isNotEmpty && m.id == msgId) ||
                (m.senderId == senderId &&
                    m.message == messageText &&
                    senderId.isNotEmpty),
          );
          if (alreadyExists) return;

          final item = LiveChatMessageModel(
            id: msgId.isNotEmpty
                ? msgId
                : DateTime.now().millisecondsSinceEpoch.toString(),
            senderId: senderId,
            senderName: senderName,
            senderAvatar: senderAvatar,
            message: messageText,
            sentAt: DateTime.now(),
          );
          setState(() => _chatMessages.add(item));

          if (messageText.contains('Sent Gift:') || messageText.contains('Superchat')) {
            final starMatch = RegExp(r'(\d+)\s*Stars').firstMatch(messageText);
            final stars = int.tryParse(starMatch?.group(1) ?? '') ?? 10;
            _triggerGiftBanner(
              sender: item.senderName,
              avatar: item.senderAvatar,
              giftName: messageText,
              stars: stars,
            );
          }
        }
      });

      conn.on('LiveReactionReceived', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final emoji =
              (raw['reactionType'] ?? raw['ReactionType'] ?? '❤️').toString();
          setState(() {
            _likesCount++;
            _recentReactions.insert(0, emoji);
            if (_recentReactions.length > 6) {
              _recentReactions.removeLast();
            }
          });
        }
      });

      conn.on('LiveCommentPinned', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final commentId =
              (raw['commentId'] ?? raw['CommentId'] ?? '').toString();
          final matched = _chatMessages.where((m) => m.id == commentId).toList();
          if (matched.isNotEmpty) {
            setState(() => _pinnedComment = matched.first);
          }
        }
      });

      conn.on('LiveCommentDeleted', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final commentId =
              (raw['commentId'] ?? raw['CommentId'] ?? '').toString();
          setState(() {
            _chatMessages.removeWhere((m) => m.id == commentId);
            if (_pinnedComment?.id == commentId) {
              _pinnedComment = null;
            }
          });
        }
      });

      conn.on('LiveJoinRequested', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final req = Map<String, dynamic>.from(raw);
          setState(() {
            _pendingGuestRequests.removeWhere((r) => r['viewerId'] == req['viewerId']);
            _pendingGuestRequests.add(req);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF6366F1),
              content: Text('${req['viewerName'] ?? 'Viewer'} requested to join live!'),
              action: SnackBarAction(
                label: 'Accept',
                textColor: Colors.white,
                onPressed: () => _acceptGuest(req['viewerId'].toString()),
              ),
            ),
          );
        }
      });

      conn.on('LiveGuestJoined', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final guest = Map<String, dynamic>.from(raw);
          setState(() {
            _activeGuests.removeWhere((g) => g['guestUserId'] == guest['guestUserId']);
            _activeGuests.add(guest);
          });
        }
      });

      conn.on('LiveGuestLeft', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final gid = raw['guestUserId']?.toString();
          setState(() {
            _activeGuests.removeWhere((g) => g['guestUserId'] == gid);
          });
        }
      });

      final currentUser = Provider.of<AppState>(context, listen: false).currentUser;
      await conn.start();
      await conn.invoke('JoinLiveStream', args: <Object>[streamId]);
      _hub = conn;

      final tv = LiveTvConferenceService(
        streamId: streamId,
        myUserId: currentUser?.userId ?? 'host',
        myDisplayName: currentUser?.displayName ?? 'Host',
        hub: conn,
        getLocalStream: () => _localStream,
      );
      tv.addListener(() {
        if (mounted) setState(() {});
      });
      await tv.joinRoom();
      _tvConf = tv;
    } catch (e) {
      if (mounted) {
        setState(() => _hubError = 'SignalR live sync degraded ($e)');
      }
    }
  }

  Future<void> _leaveHub() async {
    final streamId = _liveStream?.id;
    final conn = _hub;
    _hub = null;
    if (conn == null) return;
    try {
      if (streamId != null) {
        await conn.invoke('LeaveLiveStream', args: <Object>[streamId]);
      }
      await conn.stop();
    } catch (_) {}
  }

  void _triggerGiftBanner({
    required String sender,
    required String avatar,
    required String giftName,
    required int stars,
  }) {
    setState(() {
      _earnedStars += stars;
      _activeGiftBanner = {
        'sender': sender,
        'avatar': avatar,
        'giftName': giftName,
        'stars': stars,
      };
    });
    _giftBannerTimer?.cancel();
    _giftBannerTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _activeGiftBanner = null);
    });
  }

  Future<void> _sendBroadcasterComment() async {
    final text = _chatController.text.trim();
    if (text.isEmpty || _liveStream == null) return;
    _chatController.clear();

    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    final streamId = _liveStream!.id;

    if (_hub != null) {
      try {
        await _hub!.invoke('SendLiveComment', args: <Object>[streamId, text]);
      } catch (_) {}
    }
    if (token != null) {
      final saved = await _api.sendLiveStreamChat(token, streamId, text);
      if (saved != null &&
          mounted &&
          !_chatMessages.any(
            (m) =>
                m.id == saved.id ||
                (m.senderId == saved.senderId && m.message == saved.message),
          )) {
        setState(() => _chatMessages.add(saved));
      }
    }
  }

  Future<void> _pinComment(LiveChatMessageModel msg) async {
    setState(() => _pinnedComment = msg);
    final streamId = _liveStream?.id;
    if (_hub != null && streamId != null) {
      try {
        await _hub!.invoke('PinLiveComment', args: <Object>[streamId, msg.id]);
      } catch (_) {}
    }
  }

  Future<void> _deleteComment(LiveChatMessageModel msg) async {
    setState(() {
      _chatMessages.removeWhere((m) => m.id == msg.id);
      if (_pinnedComment?.id == msg.id) _pinnedComment = null;
    });
    final streamId = _liveStream?.id;
    if (_hub != null && streamId != null) {
      try {
        await _hub!
            .invoke('DeleteLiveComment', args: <Object>[streamId, msg.id]);
      } catch (_) {}
    }
  }

  Future<void> _endLiveFlow() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    final streamId = _liveStream?.id;

    await _audioSub?.cancel();
    try {
      await _recorder.stop();
    } catch (_) {}
    await _leaveHub();

    if (token != null && streamId != null) {
      await _api.endLiveStream(token, streamId, publishAsFullVideo: true);
    }

    if (!mounted) return;
    setState(() => _isLive = false);
    _durationTimer?.cancel();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Broadcast Ended',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Duration: ${_formatDuration(_liveDurationSeconds)}',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              'Likes: $_likesCount • Comments: ${_chatMessages.length} • Stars: $_earnedStars',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              navigator.pop();
              messenger.showSnackBar(
                const SnackBar(content: Text('Live broadcast closed cleanly.')),
              );
            },
            child: const Text('Done', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Live WebRTC Multi-Guest TV Split Screen (Up to 4 simultaneous speakers) OR Solo Studio View
          if (_activeGuests.isNotEmpty)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 56, 4, 150),
                child: buildTvBroadcastSplitGrid(
                  hostName: Provider.of<AppState>(context, listen: false).currentUser?.displayName ?? 'Host',
                  hostAvatar: Provider.of<AppState>(context, listen: false).currentUser?.avatarUrl,
                  localRenderer: _localRenderer,
                  showLocalVideo: _isCameraReady && !_isCameraOff,
                  mirrorLocal: _isFrontCamera,
                  guests: _activeGuests,
                  remoteRendererLookup: (uid) => _tvConf?.rendererFor(uid),
                  onTapRemoveGuest: (gid) => () => _removeGuest(gid),
                ),
              ),
            )
          else if (_isCameraReady && !_isCameraOff)
            RTCVideoView(
              _localRenderer,
              mirror: _isFrontCamera,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            )
          else
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF090D16)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isCameraOff
                            ? Icons.videocam_off_rounded
                            : Icons.videocam_rounded,
                        color: const Color(0xFF38BDF8),
                        size: 54,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _isCameraOff
                            ? 'Camera Paused (Audio Broadcast Active)'
                            : (_cameraError ?? 'Initializing studio camera...'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13.5,
                        ),
                      ),
                      if (_cameraError != null) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF38BDF8),
                            side: const BorderSide(color: Color(0xFF38BDF8)),
                          ),
                          onPressed: _initCamera,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Retry Camera'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

          // Readability Gradient Vignette
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.65),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.8),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),
          ),

          // 2. Top Studio Header
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            right: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () {
                        if (_isLive) {
                          _endLiveFlow();
                        } else {
                          Navigator.pop(context);
                        }
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _isLive
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF334155),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _isLive
                                ? 'LIVE • ${_formatDuration(_liveDurationSeconds)}'
                                : 'STUDIO PREVIEW',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (_isLive) ...[
                      _metricChip(Icons.visibility_rounded, '$_viewerCount'),
                      const SizedBox(width: 6),
                      _metricChip(Icons.favorite_rounded, '$_likesCount',
                          color: const Color(0xFFF43F5E)),
                      const SizedBox(width: 6),
                      _metricChip(Icons.star_rounded, '$_earnedStars',
                          color: const Color(0xFFF59E0B)),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                // Real-Time Voice FX + Language Studio Row
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    GestureDetector(
                      onTap: () {
                        final appState = context.read<AppState>();
                        showDialog(
                          context: context,
                          builder: (_) => RegionLanguageSelectorDialog(
                            currentSourceLang: _speakingLanguage,
                            currentTargetLang: _translateTargetLanguage,
                            onSave: (src, tgt) async {
                              final messenger = ScaffoldMessenger.of(context);
                              setState(() {
                                _speakingLanguage = src;
                                _translateTargetLanguage = tgt;
                              });
                              final saved = await appState.updateLanguagesAndRegion(src, tgt);
                              if (!saved) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text('Updated for stream, but server sync failed.'),
                                    backgroundColor: Colors.orange,
                                  ),
                                );
                              }
                            },
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              LanguageConfig.resolve(_speakingLanguage).flagEmoji,
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _speakingLanguage,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: Colors.white70,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                    VoiceChangerBadgePill(
                      preset: _voicePreset,
                      compact: true,
                      onTap: _openVoiceChanger,
                    ),
                    GestureDetector(
                      onTap: _toggleAiLiveTranslation,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _isAiTranslationEnabled
                              ? const Color(0xFF06B6D4).withValues(alpha: 0.25)
                              : const Color(0xFF1E293B).withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _isAiTranslationEnabled
                                ? const Color(0xFF06B6D4)
                                : Colors.white24,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.translate_rounded,
                                color: Color(0xFF38BDF8), size: 14),
                            const SizedBox(width: 5),
                            Text(
                              _isAiTranslationEnabled
                                  ? 'AI Translate ON (${LanguageConfig.resolve(_speakingLanguage).flagEmoji}→${LanguageConfig.resolve(_translateTargetLanguage).flagEmoji})'
                                  : 'AI Live Translate',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_hubError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _hubError!,
                    style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 11),
                  ),
                ],
                if (_liveSubtitlePreview.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF06B6D4).withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      _liveSubtitlePreview,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 3. Active Gift Banner
          if (_activeGiftBanner != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 130,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundImage:
                          NetworkImage(_activeGiftBanner!['avatar'].toString()),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${_activeGiftBanner!['sender']}: ${_activeGiftBanner!['giftName']}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    const Icon(Icons.star_rounded, color: Colors.white, size: 22),
                  ],
                ),
              ),
            ),

          // 4. Right Studio Hardware Controls
          Positioned(
            right: 12,
            top: MediaQuery.of(context).size.height * 0.34,
            child: Column(
              children: [
                _studioControlButton(
                  icon: Icons.cameraswitch_rounded,
                  label: 'Flip',
                  onTap: _flipCamera,
                ),
                const SizedBox(height: 12),
                _studioControlButton(
                  icon: _isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                  label: _isMuted ? 'Muted' : 'Mic On',
                  isAlert: _isMuted,
                  onTap: _toggleMute,
                ),
                const SizedBox(height: 12),
                _studioControlButton(
                  icon: _isCameraOff
                      ? Icons.videocam_off_rounded
                      : Icons.videocam_rounded,
                  label: _isCameraOff ? 'Cam Off' : 'Cam On',
                  isAlert: _isCameraOff,
                  onTap: _toggleCameraOff,
                ),
                const SizedBox(height: 12),
                _studioControlButton(
                  icon: Icons.person_add_alt_1_rounded,
                  label: _activeGuests.isEmpty ? 'Add Guest' : '${_activeGuests.length} Guests',
                  isAlert: _pendingGuestRequests.isNotEmpty,
                  onTap: _showAddGuestSheet,
                ),
                if (_recentReactions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    _recentReactions.first,
                    style: const TextStyle(fontSize: 24),
                  ),
                ],
              ],
            ),
          ),

          // 5. Bottom: Setup Controls (Pre-Live) OR Live Comments + End Live
          if (!_isLive)
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(context).padding.bottom + 20,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _titleController,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Broadcast Title',
                        labelStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: const Color(0xFF1E293B),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: _isStartingLive
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sensors_rounded,
                                color: Colors.white),
                        label: Text(
                          _isStartingLive ? 'Going Live...' : 'Go Live Now',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: _isStartingLive ? null : _startLive,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Positioned(
              left: 12,
              right: 12,
              bottom: MediaQuery.of(context).padding.bottom + 10,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_pinnedComment != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.push_pin_rounded,
                              color: Colors.white, size: 14),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${_pinnedComment!.senderName}: ${_pinnedComment!.message}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(
                    height: 150,
                    child: ListView.builder(
                      reverse: true,
                      itemCount: _chatMessages.length,
                      itemBuilder: (_, index) {
                        final msg =
                            _chatMessages[_chatMessages.length - 1 - index];
                        return GestureDetector(
                          onLongPress: () => showModalBottomSheet(
                            context: context,
                            backgroundColor: const Color(0xFF0F172A),
                            builder: (ctx) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Icon(Icons.push_pin_rounded,
                                        color: Color(0xFF38BDF8)),
                                    title: const Text('Pin Comment',
                                        style: TextStyle(color: Colors.white)),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _pinComment(msg);
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.delete_outline,
                                        color: Color(0xFFEF4444)),
                                    title: const Text('Delete Comment',
                                        style: TextStyle(color: Colors.white)),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _deleteComment(msg);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 5),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${msg.senderName}: ${msg.message}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: TextField(
                            controller: _chatController,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Reply to viewers...',
                              hintStyle: TextStyle(
                                color: Colors.white54,
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 10),
                            ),
                            onSubmitted: (_) => _sendBroadcasterComment(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.send_rounded,
                            color: Color(0xFF38BDF8)),
                        onPressed: _sendBroadcasterComment,
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: _endLiveFlow,
                        child: const Text(
                          'End Live',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _metricChip(IconData icon, String text, {Color color = Colors.white}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _studioControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isAlert = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isAlert
                  ? const Color(0xFFEF4444)
                  : Colors.black.withValues(alpha: 0.55),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
