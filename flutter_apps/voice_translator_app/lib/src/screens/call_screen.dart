import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:signalr_netcore/signalr_client.dart' as signalr;

import '../app_state.dart';
import '../call_audio_feedback.dart';
import '../config.dart';
import '../incoming_ringtone.dart';
import '../models.dart';
import '../services/audio_playback_queue.dart';
import '../services/client_vad.dart';
import '../services/language_config.dart';
import '../services/platform_audio_bridge.dart';
import '../services/realtime_voice_changer_service.dart';
import '../services/webrtc_voice_helper.dart';
import '../widgets/voice_changer_sheet.dart';
import 'video_room_screen.dart';
import 'voice_room_screen.dart';

class CallScreen extends StatefulWidget {
  const CallScreen.outgoing({
    super.key,
    required this.remoteUser,
    this.isVideo = false,
  })  : incomingCallSessionId = null,
        incomingCallerName = null,
        incomingSourceLanguage = null,
        incomingTargetLanguage = null;

  const CallScreen.incoming({
    super.key,
    required this.remoteUser,
    required this.incomingCallSessionId,
    required this.incomingCallerName,
    required this.incomingSourceLanguage,
    required this.incomingTargetLanguage,
    this.isVideo = false,
  });

  final AppUser remoteUser;
  final String? incomingCallSessionId;
  final String? incomingCallerName;
  final String? incomingSourceLanguage;
  final String? incomingTargetLanguage;
  final bool isVideo;

  bool get isIncoming => incomingCallSessionId != null;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> with SingleTickerProviderStateMixin {
  static const _sampleRate = 16000;
  static const _channels = 1;
  static const _bytesPerSample = 2;
  static const _chunkMilliseconds = 850; // 850ms low-latency phrase window for real-time speech translation

  final recorder = AudioRecorder();
  final audioBuffer = BytesBuilder(copy: false);
  final localRenderer = RTCVideoRenderer();
  final remoteRenderer = RTCVideoRenderer();
  final audioFeedback = CallAudioFeedback();
  late final AudioPlaybackQueue playbackQueue;
  final clientVad = ClientVad(energyThreshold: 0.012);

  signalr.HubConnection? hub;
  RTCPeerConnection? peerConnection;
  MediaStream? localStream;
  MediaStream? remoteStream;
  final List<RTCIceCandidate> _pendingIceCandidates = [];
  bool _remoteDescriptionSet = false;
  StreamSubscription<Uint8List>? audioSubscription;
  Timer? _durationTimer;
  Timer? _ringingTimeoutTimer;
  Timer? _speechInactivityTimer;
  Timer? _fallbackVoiceTimer;

  var sourceLanguage = 'bn-BD';
  var targetLanguage = 'en-US';
  var status = 'ready'; // ready, incoming, ringing, connecting, live, ended
  var translationState = 'idle'; // idle, listening, translating, speaking, error
  var statusMessage = '';

  var originalSubtitle = '';
  var translatedSubtitle = '';
  String? callSessionId;
  int _callDurationSeconds = 0;
  int _longSequenceCounter = 0;

  bool isMuted = false;
  bool isSpeakerOn = true;
  bool isCameraOn = true;
  bool isFrontCamera = true;
  bool _isOnHold = false;
  bool _isRemoteMuted = false;
  bool _isRemoteOnHold = false;
  bool _isMinimizedPip = false;
  final List<Map<String, String>> _inCallMessages = [];
  bool isLocalSpeaking = false;
  bool isRemoteSpeaking = false;
  bool _isLocalFullScreen = false;
  bool _isImmersiveVideo = false;
  bool _isBrowserFullscreen = false;
  bool _isVideoCall = false;
  bool _liveMediaStarted = false;
  bool _iceRestartAttempted = false;
  bool _isWebAudioBlocked = false;
  bool _micUnavailable = false;
  bool _muteOriginalDuringTranslation = true;
  int _inFlightAudioChunks = 0;
  Timer? _audioHealthTimer;

  bool get _isDifferentLanguages {
    final s = LanguageConfig.resolve(sourceLanguage).code.split(RegExp(r'[-_]')).first.toLowerCase();
    final t = LanguageConfig.resolve(targetLanguage).code.split(RegExp(r'[-_]')).first.toLowerCase();
    return s != t;
  }

  bool get _shouldMuteRawRemoteAudio =>
      !isSpeakerOn || (_muteOriginalDuringTranslation && _isDifferentLanguages);

  void _applyRemoteAudioRouting() {
    final muteRaw = _shouldMuteRawRemoteAudio;
    PlatformAudioBridge.setWebRemoteAudioMuted(muteRaw);
    if (remoteStream != null) {
      for (final track in remoteStream!.getAudioTracks()) {
        track.enabled = !muteRaw;
      }
    }
    playbackQueue.setMuted(!isSpeakerOn);
  }
  Map<Object?, Object?>? _pendingOffer;
  bool _userManuallySetLanguageInCall = false;
  String? _activeSubtitleSrcLang;
  String? _activeSubtitleTgtLang;
  final Set<String> _handledTranslationKeys = <String>{};
  final List<Map<String, dynamic>> _pendingOutgoingAudioChunks = [];
  VoiceChangerPreset _voicePreset = RealtimeVoiceChangerService.presets.first;
  VoiceChangerPreset _remoteVoicePreset = RealtimeVoiceChangerService.presets.first;
  String? _currentUserIdCache;
  late final Future<void> _renderersReady;

  late final AnimationController _waveController;

  bool get _live => status == 'live';

  @override
  void initState() {
    super.initState();
    _isVideoCall = widget.isVideo;
    isCameraOn = widget.isVideo;
    playbackQueue = AudioPlaybackQueue();

    // Echo guard: when translated speech is playing on speaker, suppress mic buffer echo
    playbackQueue.isPlayingNotifier.addListener(() {
      final isPlaying = playbackQueue.isPlayingNotifier.value;
      clientVad.isAcousticEchoGuardActive = isPlaying;
      if (mounted) {
        setState(() {
          isRemoteSpeaking = isPlaying;
          if (isPlaying) {
            translationState = 'speaking';
          } else if (translationState == 'speaking') {
            translationState = 'idle';
          }
        });
      }
    });

    playbackQueue.currentSubtitleNotifier.addListener(() {
      if (mounted) {
        setState(() => translatedSubtitle = playbackQueue.currentSubtitleNotifier.value);
      }
    });

    playbackQueue.currentOriginalSubtitleNotifier.addListener(() {
      if (mounted) {
        setState(() => originalSubtitle = playbackQueue.currentOriginalSubtitleNotifier.value);
      }
    });

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    callSessionId = widget.incomingCallSessionId;

    _renderersReady = _initRenderers();
    PlatformAudioBridge.resumeWebAudio();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    if (widget.isIncoming) {
      status = 'incoming';
      unawaited(IncomingRingtone.start());
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && status == 'ready') {
          _runCallAction(_startOutgoingCall);
        }
      });
    }
  }

  bool _languagesInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentUser = context.read<AppState>().currentUser;
    _currentUserIdCache ??= currentUser?.userId;
    if (!_languagesInitialized) {
      _languagesInitialized = true;
      final prefSource = currentUser?.preferredSourceLanguage ?? '';
      final prefTarget = currentUser?.preferredTargetLanguage ?? '';
      if (widget.isIncoming) {
        sourceLanguage = LanguageConfig.resolve(
          prefSource.isNotEmpty
              ? prefSource
              : (widget.incomingSourceLanguage ?? 'bn-BD'),
        ).code;
        targetLanguage = LanguageConfig.resolve(
          prefTarget.isNotEmpty
              ? prefTarget
              : (widget.incomingTargetLanguage ??
                  (widget.remoteUser.preferredSourceLanguage.isNotEmpty
                      ? widget.remoteUser.preferredSourceLanguage
                      : 'en-US')),
        ).code;
      } else {
        sourceLanguage = LanguageConfig.resolve(
          prefSource.isNotEmpty ? prefSource : 'bn-BD',
        ).code;
        targetLanguage = LanguageConfig.resolve(
          prefTarget.isNotEmpty
              ? prefTarget
              : (widget.remoteUser.preferredSourceLanguage.isNotEmpty
                  ? widget.remoteUser.preferredSourceLanguage
                  : 'en-US'),
        ).code;
      }
    }
  }

  Future<void> _initRenderers() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    _callDurationSeconds = 0;
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _live) {
        setState(() => _callDurationSeconds++);
      }
    });
  }

  String _formatDuration(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _ringingTimeoutTimer?.cancel();
    _speechInactivityTimer?.cancel();
    _fallbackVoiceTimer?.cancel();
    _audioHealthTimer?.cancel();
    _durationTimer?.cancel();
    _waveController.dispose();
    _closeMedia();
    playbackQueue.dispose();
    audioFeedback.dispose();
    localRenderer.dispose();
    remoteRenderer.dispose();
    recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isIncoming
        ? (widget.incomingCallerName ?? widget.remoteUser.displayName)
        : widget.remoteUser.displayName;
    final hasRemoteVideo =
        remoteStream != null && (remoteStream!.getVideoTracks().isNotEmpty);
    final hasLocalVideo =
        localStream != null && (localStream!.getVideoTracks().isNotEmpty) && isCameraOn;
    final showRemoteMain = _isVideoCall && hasRemoteVideo && (!_isLocalFullScreen || !hasLocalVideo);
    final showLocalMain = _isVideoCall && !showRemoteMain && hasLocalVideo;
    final isRemoteRenderedInVideoOverlay = _isVideoCall && hasRemoteVideo && status != 'incoming';

    return Listener(
      onPointerDown: (_) {
        PlatformAudioBridge.resumeWebAudio();
        if (kIsWeb && _isWebAudioBlocked && !PlatformAudioBridge.isWebAudioPlaybackBlocked()) {
          setState(() => _isWebAudioBlocked = false);
        }
      },
      child: Scaffold(
      backgroundColor: const Color(0xFF020617),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Keep remoteRenderer mounted once even on audio-only calls so WebRTC remote audio plays on Web
          if (!isRemoteRenderedInVideoOverlay)
            Positioned(
              left: 0,
              top: 0,
              width: 1,
              height: 1,
              child: Opacity(
                opacity: 0.01,
                child: RTCVideoView(remoteRenderer),
              ),
            ),

          // 1. True Full-Screen Video Background for Video Calls
          if (showRemoteMain)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _isImmersiveVideo = !_isImmersiveVideo),
                child: RTCVideoView(
                  remoteRenderer,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              ),
            )
          else if (showLocalMain)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _isImmersiveVideo = !_isImmersiveVideo),
                child: RTCVideoView(
                  localRenderer,
                  mirror: isFrontCamera,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              ),
            )
          else if (_isVideoCall)
            Positioned.fill(
              child: _buildRemoteVideoCanvas(title),
            )
          else
            Positioned.fill(
              child: _buildCosmicAudioBackground(),
            ),

          // 2. Minimized Floating WhatsApp-Style PiP Call Pill OR Full Call View
          if (_isMinimizedPip && status != 'incoming')
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: GestureDetector(
                  onTap: () => setState(() => _isMinimizedPip = false),
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF065F46),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF34D399), width: 1.5),
                      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 16)],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_isVideoCall ? Icons.videocam_rounded : Icons.call_rounded, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                            Text(
                              _isOnHold ? 'On Hold • ${_formatDuration(_callDurationSeconds)}' : _formatDuration(_callDurationSeconds),
                              style: const TextStyle(color: Color(0xFFA7F3D0), fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          tooltip: 'Mute/Unmute',
                          icon: Icon(isMuted ? Icons.mic_off : Icons.mic, color: Colors.white, size: 18),
                          onPressed: _toggleMute,
                        ),
                        IconButton(
                          tooltip: 'Expand Call',
                          icon: const Icon(Icons.open_in_full_rounded, color: Colors.white, size: 18),
                          onPressed: () => setState(() => _isMinimizedPip = false),
                        ),
                        IconButton(
                          tooltip: 'End Call',
                          icon: const Icon(Icons.call_end_rounded, color: Colors.redAccent, size: 18),
                          onPressed: () => _runCallAction(_endCall),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else if (status == 'incoming')
            _buildFullScreenIncomingCallView(title)
          else if (_isVideoCall)
            // Active Full Screen Video Call Layout
            _buildFullScreenVideoCallOverlay(title, hasRemoteVideo: hasRemoteVideo, showRemoteMain: showRemoteMain)
          else
            // Audio Call / Ringing Full Screen Layout
            _buildFullScreenAudioCallView(title),
        ],
      ),
    ),
    );
  }

  // Full Screen Incoming Call View (WhatsApp / Imo Style)
  Widget _buildFullScreenIncomingCallView(String title) {
    return SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  widget.isVideo ? Icons.videocam_rounded : Icons.phone_in_talk_rounded,
                  color: const Color(0xFF38BDF8),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  'Incoming ${widget.isVideo ? 'Video' : 'Voice'} Call',
                  style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),

          // Pulsing Avatar
          AnimatedBuilder(
            animation: _waveController,
            builder: (context, _) {
              final scale = 1.0 + (_waveController.value * 0.18);
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF38BDF8), width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                        blurRadius: 28,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: _buildRemoteAvatar(
                    const Icon(Icons.person, size: 70, color: Colors.white),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'SkayHigh Real-Time AI Live Translation Call',
            style: TextStyle(color: Color(0xFF38BDF8), fontSize: 13, fontWeight: FontWeight.w500),
          ),
          const Spacer(),

          // Floating Accept / Decline Action Buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FloatingActionButton.large(
                      heroTag: 'incomingRejectBtn',
                      backgroundColor: const Color(0xFFEF4444),
                      elevation: 8,
                      onPressed: () => _runCallAction(_rejectIncomingCall),
                      child: const Icon(Icons.call_end, color: Colors.white, size: 36),
                    ),
                    const SizedBox(height: 10),
                    const Text('Decline', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FloatingActionButton.large(
                      heroTag: 'incomingAcceptBtn',
                      backgroundColor: const Color(0xFF10B981),
                      elevation: 8,
                      onPressed: () => _runCallAction(_acceptIncomingCall),
                      child: Icon(widget.isVideo ? Icons.videocam : Icons.call, color: Colors.white, size: 36),
                    ),
                    const SizedBox(height: 10),
                    const Text('Accept', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Full Screen Audio Call View (Cosmic Ambient Full Bleed)
  Widget _buildFullScreenAudioCallView(String title) {
    return SafeArea(
      child: Column(
        children: [
          // Top Floating Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 32),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _isOnHold
                                  ? 'ON HOLD • ${_formatDuration(_callDurationSeconds)}'
                                  : (_isRemoteOnHold
                                      ? 'PARTNER ON HOLD • ${_formatDuration(_callDurationSeconds)}'
                                      : (_live ? 'Live • ${_formatDuration(_callDurationSeconds)}' : status.toUpperCase())),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _isOnHold || _isRemoteOnHold
                                    ? Colors.amberAccent
                                    : (_live ? const Color(0xFF34D399) : Colors.white60),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (_isRemoteMuted) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.mic_off_rounded, color: Colors.redAccent, size: 13),
                            const SizedBox(width: 2),
                            const Text('Muted', style: TextStyle(color: Colors.redAccent, fontSize: 11)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                // Minimize to WhatsApp-style floating card
                IconButton(
                  tooltip: 'Minimize Call (PiP)',
                  icon: const Icon(Icons.picture_in_picture_alt_rounded, color: Colors.white70, size: 21),
                  onPressed: () => setState(() => _isMinimizedPip = !_isMinimizedPip),
                ),
                // Add Participant -> Group Call upgrade
                IconButton(
                  tooltip: 'Add People (Group Call)',
                  icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white70, size: 21),
                  onPressed: _upgradeToGroupCall,
                ),
                // Language Configuration Selector Pill
                GestureDetector(
                  onTap: _openCallLanguageSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(LanguageConfig.resolve(sourceLanguage).flagEmoji, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          LanguageConfig.resolve(sourceLanguage).code.split('-').first.toUpperCase(),
                          style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                        const Text(' ➔ ', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 12)),
                        Text(LanguageConfig.resolve(targetLanguage).flagEmoji, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          LanguageConfig.resolve(targetLanguage).code.split('-').first.toUpperCase(),
                          style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white70, size: 15),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Centered Audio Visualizer with Pulsing Caller Avatar
          _buildCenterVisualizer(),
          const SizedBox(height: 16),

          // Live Subtitle Indicator + Real-Time Voice Effect Selector
          _buildAudioRecoveryBanner(),
          _buildLiveStatusBadge(),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                VoiceChangerBadgePill(
                  preset: _voicePreset,
                  onTap: _openCallVoiceChangerSheet,
                ),
                if (_isDifferentLanguages)
                  GestureDetector(
                    onTap: () {
                      PlatformAudioBridge.resumeWebAudio();
                      setState(() => _muteOriginalDuringTranslation = !_muteOriginalDuringTranslation);
                      _applyRemoteAudioRouting();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _muteOriginalDuringTranslation
                            ? const Color(0xFF0F766E).withValues(alpha: 0.35)
                            : Colors.white10,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _muteOriginalDuringTranslation
                              ? const Color(0xFF14B8A6).withValues(alpha: 0.65)
                              : Colors.white24,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _muteOriginalDuringTranslation ? Icons.translate : Icons.hearing,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _muteOriginalDuringTranslation ? 'AI Voice Only' : 'Original + AI',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Real-Time Subtitles Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildSubtitlesCard(),
          ),

          const Spacer(),

          // Bottom Floating Controls
          _buildControlsBar(),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // Full Screen Video Call Overlay (Edge-to-Edge with floating PIP)
  Widget _buildFullScreenVideoCallOverlay(
    String title, {
    bool hasRemoteVideo = false,
    bool showRemoteMain = false,
  }) {
    final showLocalPip = isCameraOn && (showRemoteMain || !hasRemoteVideo);
    final showRemotePip = !showRemoteMain && hasRemoteVideo;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Top Floating Header Bar + Compact Language & Voice FX Row
        if (!_isImmersiveVideo)
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                            ),
                          ),
                          Text(
                            _live ? 'Live • ${_formatDuration(_callDurationSeconds)}' : status.toUpperCase(),
                            style: TextStyle(
                              color: _live ? const Color(0xFF34D399) : Colors.white60,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Minimize Call (PiP)',
                      icon: const Icon(Icons.picture_in_picture_alt_rounded, color: Colors.white, size: 22),
                      onPressed: () => setState(() => _isMinimizedPip = !_isMinimizedPip),
                    ),
                    IconButton(
                      tooltip: 'Add People (Group Call)',
                      icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 22),
                      onPressed: _upgradeToGroupCall,
                    ),
                    IconButton(
                      icon: Icon(
                        _isBrowserFullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                      tooltip: 'Toggle Full Screen',
                      onPressed: () {
                        final fs = PlatformAudioBridge.toggleWebFullscreen();
                        setState(() {
                          _isBrowserFullscreen = fs;
                          if (!kIsWeb) {
                            _isImmersiveVideo = !_isImmersiveVideo;
                          }
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white, size: 24),
                      tooltip: 'Switch Camera',
                      onPressed: _switchCamera,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    GestureDetector(
                      onTap: _openCallLanguageSheet,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(LanguageConfig.resolve(sourceLanguage).flagEmoji, style: const TextStyle(fontSize: 13)),
                            const Text(' ⇄ ', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold)),
                            Text(LanguageConfig.resolve(targetLanguage).flagEmoji, style: const TextStyle(fontSize: 13)),
                            const SizedBox(width: 4),
                            const Icon(Icons.translate_rounded, color: Color(0xFF38BDF8), size: 13),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: VoiceChangerBadgePill(
                        preset: _voicePreset,
                        compact: true,
                        onTap: _openCallVoiceChangerSheet,
                      ),
                    ),
                    if (_isDifferentLanguages) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          PlatformAudioBridge.resumeWebAudio();
                          setState(() => _muteOriginalDuringTranslation = !_muteOriginalDuringTranslation);
                          _applyRemoteAudioRouting();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _muteOriginalDuringTranslation
                                ? const Color(0xFF0F766E).withValues(alpha: 0.75)
                                : Colors.black54,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            _muteOriginalDuringTranslation ? 'AI Voice Only' : 'Orig + AI',
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                _buildAudioRecoveryBanner(),
              ],
            ),
          ),

        // Real-Time Translated Subtitle Floating Bubble (Lower Third)
        if (!_isImmersiveVideo)
          Positioned(
            left: 20,
            right: 20,
            bottom: 110,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.translate_rounded, color: Color(0xFF38BDF8), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      translatedSubtitle.isNotEmpty
                          ? translatedSubtitle
                          : (originalSubtitle.isNotEmpty ? originalSubtitle : 'Live voice translation streaming...'),
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // PiP Camera Tile (Bottom Right — tap to swap Local/Remote Full Screen)
        if ((showLocalPip && showRemoteMain) || showRemotePip)
          Positioned(
            right: 16,
            bottom: _isImmersiveVideo ? 24 : 170,
            width: 108,
            height: 152,
            child: GestureDetector(
              onTap: () {
                if (hasRemoteVideo) {
                  setState(() => _isLocalFullScreen = !_isLocalFullScreen);
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF38BDF8), width: 2),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 14, offset: Offset(0, 4)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: showRemotePip
                      ? RTCVideoView(
                          remoteRenderer,
                          objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                        )
                      : (localStream != null
                          ? RTCVideoView(
                              localRenderer,
                              mirror: isFrontCamera,
                              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                            )
                          : Container(
                              color: const Color(0xFF1E293B),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.videocam_outlined, color: Color(0xFF38BDF8), size: 28),
                                  SizedBox(height: 4),
                                  Text('Local Preview', style: TextStyle(color: Colors.white70, fontSize: 10)),
                                ],
                              ),
                            )),
                ),
              ),
            ),
          ),

        // Bottom Call Controls Bar
        if (!_isImmersiveVideo)
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).padding.bottom + 12,
            child: _buildControlsBar(),
          ),
      ],
    );
  }

  /// Builds the remote caller's circular avatar without requesting placeholder CORS URLs.
  Widget _buildRemoteAvatar(Widget fallback) {
    final url = widget.remoteUser.avatarUrl;
    final hasValidUrl = url != null && url.isNotEmpty && !url.contains('i.pravatar.cc');
    return ClipOval(
      child: hasValidUrl
          ? Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
            )
          : fallback,
    );
  }

  Widget _buildRemoteVideoCanvas(String title) {
    final initialFallback = Container(
      color: const Color(0xFF4338CA),
      child: Center(
        child: Text(
          title.isNotEmpty ? title[0].toUpperCase() : '?',
          style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold),
        ),
      ),
    );
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.1),
          radius: 1.1,
          colors: [
            Color(0xFF1E1B4B),
            Color(0xFF0F172A),
            Color(0xFF020617),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ambient Animated Wave
          AnimatedBuilder(
            animation: _waveController,
            builder: (context, _) {
              final scale = 1.0 + (_waveController.value * 0.22);
              final opacity = (1.0 - _waveController.value).clamp(0.0, 1.0) * 0.35;
              return Container(
                width: 220 * scale,
                height: 220 * scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF6366F1).withValues(alpha: opacity),
                ),
              );
            },
          ),
          // Remote Caller Profile Image with Live Ring
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _live ? const Color(0xFF10B981) : const Color(0xFF38BDF8),
                    width: 3.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (_live ? const Color(0xFF10B981) : const Color(0xFF38BDF8)).withValues(alpha: 0.4),
                      blurRadius: 28,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: _buildRemoteAvatar(initialFallback),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: _live ? const Color(0x3310B981) : Colors.white12,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _live ? const Color(0xFF10B981) : Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _live ? const Color(0xFF10B981) : Colors.amberAccent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _live ? 'Live HD Video • ${_formatDuration(_callDurationSeconds)}' : 'Connecting HD Video...',
                      style: TextStyle(
                        color: _live ? const Color(0xFF34D399) : Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCosmicAudioBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.2),
          radius: 1.2,
          colors: [
            Color(0xFF1E293B),
            Color(0xFF0F172A),
            Color(0xFF020617),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBanner() {
    final srcInfo = LanguageConfig.resolve(sourceLanguage);
    final tgtInfo = LanguageConfig.resolve(targetLanguage);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF334155)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF38BDF8)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.translate_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isVideo
                      ? 'Google Cloud Speech-to-Speech Video Call'
                      : 'Google Cloud Speech-to-Speech Voice Call',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  '${srcInfo.flagEmoji} ${srcInfo.displayName} ⇄ ${tgtInfo.flagEmoji} ${tgtInfo.displayName} (Real-Time Audio)',
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageSelectorPanel({VoidCallback? onUpdated}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildLanguageDropdown(
              label: 'My Speaking Language',
              value: sourceLanguage,
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    sourceLanguage = val;
                    _userManuallySetLanguageInCall = true;
                    _activeSubtitleSrcLang = null;
                    _activeSubtitleTgtLang = null;
                  });
                  onUpdated?.call();
                  _syncLanguageUpdate();
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: IconButton(
              icon: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF38BDF8), size: 24),
              onPressed: () {
                setState(() {
                  final tmp = sourceLanguage;
                  sourceLanguage = targetLanguage;
                  targetLanguage = tmp;
                  _userManuallySetLanguageInCall = true;
                  _activeSubtitleSrcLang = null;
                  _activeSubtitleTgtLang = null;
                });
                onUpdated?.call();
                _syncLanguageUpdate();
              },
            ),
          ),
          Expanded(
            child: _buildLanguageDropdown(
              label: 'Target Translation',
              value: targetLanguage,
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    targetLanguage = val;
                    _userManuallySetLanguageInCall = true;
                    _activeSubtitleSrcLang = null;
                    _activeSubtitleTgtLang = null;
                  });
                  onUpdated?.call();
                  _syncLanguageUpdate();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  static final RegExp _guidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool _isValidCallGuid(String? id) =>
      id != null && !id.startsWith('call-') && _guidPattern.hasMatch(id);

  void _syncLanguageUpdate({bool persistProfile = true}) {
    _applyRemoteAudioRouting();
    final id = callSessionId;
    if (_isValidCallGuid(id) && hub != null) {
      try {
        unawaited(
          Future<void>.sync(() => hub!.invoke('UpdateCallLanguages', args: <Object>[id!, sourceLanguage, targetLanguage]))
              .catchError((Object e) {
            debugPrint('[CallScreen] UpdateCallLanguages error: $e');
          }),
        );
      } catch (e) {
        debugPrint('[CallScreen] UpdateCallLanguages dispatch skipped: $e');
      }
    }
    if (persistProfile && mounted) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      final srcLabel = LanguageConfig.resolve(sourceLanguage).displayName;
      final tgtLabel = LanguageConfig.resolve(targetLanguage).displayName;
      unawaited(
        context.read<AppState>().updateLanguagesAndRegion(sourceLanguage, targetLanguage).then((ok) {
          if (!mounted) return;
          if (!ok && messenger != null) {
            messenger.showSnackBar(
              const SnackBar(
                content: Text('Language applied for this call, but server profile save failed.'),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 2),
              ),
            );
          } else if (ok && messenger != null) {
            messenger.showSnackBar(
              SnackBar(
                content: Text('Call language: $srcLabel -> $tgtLabel'),
                backgroundColor: const Color(0xFF0F766E),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }),
      );
    }
  }

  Future<void> _pickLanguageForCall({required bool isSource, VoidCallback? onUpdated}) async {
    String query = '';
    final currentCode = isSource ? sourceLanguage : targetLanguage;
    final selected = await showModalBottomSheet<SupportedLanguage>(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filtered = LanguageConfig.languages.where((lang) {
            if (query.trim().isEmpty) return true;
            final q = query.toLowerCase();
            return lang.displayName.toLowerCase().contains(q) ||
                lang.nativeName.toLowerCase().contains(q) ||
                lang.code.toLowerCase().contains(q);
          }).toList();
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
            child: DraggableScrollableSheet(
              initialChildSize: 0.72,
              maxChildSize: 0.92,
              minChildSize: 0.45,
              expand: false,
              builder: (_, scrollCtrl) => Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isSource ? 'Select My Speaking Language' : 'Select Target Translation Language',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: TextField(
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      onChanged: (v) => setSheetState(() => query = v),
                      decoration: InputDecoration(
                        hintText: 'Search language (e.g. Bangla, English, Arabic)...',
                        hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                        prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 18),
                        filled: true,
                        fillColor: Colors.white10,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      itemCount: filtered.length,
                      itemBuilder: (_, idx) {
                        final lang = filtered[idx];
                        final isCurrent = lang.code == LanguageConfig.resolve(currentCode).code;
                        return ListTile(
                          leading: Text(lang.flagEmoji, style: const TextStyle(fontSize: 24)),
                          title: Text(lang.displayName, style: const TextStyle(color: Colors.white, fontSize: 14)),
                          subtitle: Text(lang.nativeName, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                          trailing: isCurrent
                              ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981))
                              : null,
                          onTap: () => Navigator.pop(ctx, lang),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (selected != null && mounted) {
      setState(() {
        _userManuallySetLanguageInCall = true;
        _activeSubtitleSrcLang = null;
        _activeSubtitleTgtLang = null;
        if (isSource) {
          sourceLanguage = selected.code;
        } else {
          targetLanguage = selected.code;
        }
      });
      if (onUpdated != null) {
        onUpdated.call();
      } else {
        _syncLanguageUpdate();
      }
    }
  }

  Widget _buildLanguageDropdown({
    required String label,
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    final resolved = LanguageConfig.resolve(value);
    final isSource = label.toLowerCase().contains('speaking');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: () => _pickLanguageForCall(
            isSource: isSource,
            onUpdated: () => onChanged(isSource ? sourceLanguage : targetLanguage),
          ),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              children: [
                Text(resolved.flagEmoji, style: const TextStyle(fontSize: 15)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    resolved.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF94A3B8), size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCenterVisualizer() {
    final isSpeakingNow = isLocalSpeaking || isRemoteSpeaking || translationState == 'speaking';

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer Pulsing Glow Wave Animation
          if (isSpeakingNow)
            AnimatedBuilder(
              animation: _waveController,
              builder: (context, child) {
                final scale = 1.0 + (_waveController.value * 0.28);
                final opacity = (1.0 - _waveController.value).clamp(0.0, 1.0) * 0.6;
                return Container(
                  width: 170 * scale,
                  height: 170 * scale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF06B6D4).withValues(alpha: opacity),
                  ),
                );
              },
            ),

          // Central Speaker Visualizer Circle
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isSpeakingNow
                    ? [const Color(0xFF06B6D4), const Color(0xFF3B82F6)]
                    : [const Color(0xFF334155), const Color(0xFF1E293B)],
              ),
              border: Border.all(
                color: isSpeakingNow ? const Color(0xFF67E8F9) : const Color(0xFF475569),
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSpeakingNow ? const Color(0xFF06B6D4).withValues(alpha: 0.45) : Colors.black38,
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.isVideo
                      ? (isSpeakingNow ? Icons.graphic_eq_rounded : Icons.videocam_rounded)
                      : (isSpeakingNow ? Icons.graphic_eq_rounded : Icons.phone_in_talk_rounded),
                  size: 48,
                  color: Colors.white,
                ),
                const SizedBox(height: 6),
                Text(
                  isSpeakingNow ? 'SPEAKING' : (_live ? 'LISTENING' : status.toUpperCase()),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioRecoveryBanner() {
    if (!_live || (!_isWebAudioBlocked && !_micUnavailable)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          if (_isWebAudioBlocked)
            GestureDetector(
              onTap: () {
                PlatformAudioBridge.resumeWebAudio();
                PlatformAudioBridge.ensureWebRemoteAudioPlaying();
                if (mounted) {
                  setState(() => _isWebAudioBlocked = PlatformAudioBridge.isWebAudioPlaybackBlocked());
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.volume_up_rounded, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Tap here to enable call sound',
                      style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          if (_micUnavailable)
            GestureDetector(
              onTap: _retryLocalMicrophone,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.mic_off_rounded, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Mic blocked — tap to allow mic',
                      style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLiveStatusBadge() {
    IconData statusIcon = Icons.sensors;
    Color statusColor = const Color(0xFF38BDF8);
    String statusText = '✨ Gemini Live Translation Active';

    if (translationState == 'translating') {
      statusIcon = Icons.language_rounded;
      statusColor = const Color(0xFFF59E0B);
      statusText = '🌐 Gemini Live Translating...';
    } else if (translationState == 'speaking' || isRemoteSpeaking) {
      statusIcon = Icons.volume_up_rounded;
      statusColor = const Color(0xFF10B981);
      statusText = '🔊 Playing translated voice audio';
    } else if (isLocalSpeaking) {
      statusIcon = Icons.mic_rounded;
      statusColor = const Color(0xFF06B6D4);
      statusText = '🎙️ Listening to your speech stream...';
    } else if (statusMessage.isNotEmpty) {
      statusIcon = Icons.info_outline;
      statusColor = const Color(0xFFE2E8F0);
      statusText = statusMessage;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: statusColor.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(statusIcon, color: statusColor, size: 16),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  statusText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubtitlesCard() {
    final srcInfo = LanguageConfig.resolve(_activeSubtitleSrcLang ?? sourceLanguage);
    final tgtInfo = LanguageConfig.resolve(_activeSubtitleTgtLang ?? targetLanguage);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF334155)),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Original Speech Subtitle Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF334155),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'ORIGINAL (${srcInfo.code})',
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
              const Spacer(),
              if (isLocalSpeaking)
                const Text(
                  '🎙️ Spoken',
                  style: TextStyle(color: Color(0xFF38BDF8), fontSize: 10, fontWeight: FontWeight.w600),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            originalSubtitle.isEmpty ? 'Waiting for speech input...' : originalSubtitle,
            style: TextStyle(
              color: originalSubtitle.isEmpty ? const Color(0xFF64748B) : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Divider(color: Color(0xFF334155), height: 24),

          // Translated Speech Subtitle Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF059669), Color(0xFF10B981)],
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'TRANSLATED VOICE (${tgtInfo.code})',
                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
              const Spacer(),
              if (isRemoteSpeaking)
                const Text(
                  '🔊 Playing',
                  style: TextStyle(color: Color(0xFF34D399), fontSize: 10, fontWeight: FontWeight.w600),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            translatedSubtitle.isEmpty ? 'Translated voice audio will stream here...' : translatedSubtitle,
            style: TextStyle(
              color: translatedSubtitle.isEmpty ? const Color(0xFF64748B) : const Color(0xFF67E8F9),
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFF334155)),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 20, offset: Offset(0, 8)),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
          // Microphone Toggle
          IconButton.filled(
            onPressed: _toggleMute,
            icon: Icon(isMuted ? Icons.mic_off_rounded : Icons.mic_rounded),
            style: IconButton.styleFrom(
              backgroundColor: isMuted ? const Color(0xFFEF4444) : const Color(0xFF1E293B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(10),
            ),
          ),
          const SizedBox(width: 6),

          // Speaker Audio Playback Toggle
          IconButton.filled(
            tooltip: isSpeakerOn ? 'Speaker On' : 'Speaker Off',
            onPressed: _toggleSpeaker,
            icon: Icon(isSpeakerOn ? Icons.volume_up_rounded : Icons.volume_off_rounded),
            style: IconButton.styleFrom(
              backgroundColor: isSpeakerOn ? const Color(0xFF1E293B) : const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(10),
            ),
          ),
          const SizedBox(width: 6),

          // Audio <-> Video Upgrade/Toggle (WhatsApp style)
          IconButton.filled(
            tooltip: _isVideoCall ? (isCameraOn ? 'Turn Camera Off' : 'Turn Camera On') : 'Switch to Video Call',
            onPressed: _isVideoCall ? _toggleCamera : _upgradeAudioToVideo,
            icon: Icon(_isVideoCall ? (isCameraOn ? Icons.videocam_rounded : Icons.videocam_off_rounded) : Icons.videocam_outlined),
            style: IconButton.styleFrom(
              backgroundColor: _isVideoCall
                  ? (isCameraOn ? const Color(0xFF1E293B) : const Color(0xFFEF4444))
                  : const Color(0xFF1E293B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(10),
            ),
          ),
          const SizedBox(width: 6),

          // Hold / Resume Call Toggle (WhatsApp style)
          IconButton.filled(
            tooltip: _isOnHold ? 'Resume Call' : 'Hold Call',
            onPressed: _toggleHold,
            icon: Icon(_isOnHold ? Icons.play_arrow_rounded : Icons.pause_rounded),
            style: IconButton.styleFrom(
              backgroundColor: _isOnHold ? const Color(0xFFF59E0B) : const Color(0xFF1E293B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(10),
            ),
          ),
          const SizedBox(width: 6),

          // In-Call Quick Chat Sheet (WhatsApp style)
          IconButton.filled(
            tooltip: 'In-Call Chat',
            onPressed: _openInCallChatSheet,
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF1E293B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(10),
            ),
          ),
          const SizedBox(width: 6),

          // Switch Front/Rear Camera (for video calls)
          if (_isVideoCall) ...[
            IconButton.filled(
              tooltip: 'Switch Camera',
              onPressed: _switchCamera,
              icon: const Icon(Icons.cameraswitch_rounded),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(10),
              ),
            ),
            const SizedBox(width: 6),
          ],

          // Main Call Action Button (Start / Accept / End)
          if (widget.isIncoming && status == 'incoming') ...[
            FloatingActionButton.extended(
              heroTag: 'acceptCallBtn',
              onPressed: () => _runCallAction(_acceptIncomingCall),
              icon: const Icon(Icons.call, color: Colors.white),
              label: const Text('Accept', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              backgroundColor: const Color(0xFF10B981),
            ),
            const SizedBox(width: 6),
            FloatingActionButton.extended(
              heroTag: 'rejectCallBtn',
              onPressed: () => _runCallAction(_rejectIncomingCall),
              icon: const Icon(Icons.call_end, color: Colors.white),
              label: const Text('Reject', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              backgroundColor: const Color(0xFFEF4444),
            ),
          ] else ...[
            FloatingActionButton(
              heroTag: 'mainCallActionBtn',
              onPressed: () => _runCallAction(_endCall),
              backgroundColor: const Color(0xFFEF4444),
              child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 28),
            ),
          ],
        ],
      ),
      ),
    );
  }

  String _toSafeGuid(String rawId) {
    if (rawId.isEmpty) return '00000000-0000-0000-0000-000000000001';
    final guidRegex = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
    if (guidRegex.hasMatch(rawId)) return rawId;
    final clean = rawId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').padRight(32, '0').substring(0, 32);
    final buffer = StringBuffer();
    for (int i = 0; i < 32; i++) {
      final code = clean.codeUnitAt(i);
      buffer.write((code % 16).toRadixString(16));
    }
    final hex = buffer.toString();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  Future<void> _runCallAction(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Call action error: $error');
      await _closeMedia();
      if (mounted) _setStatus(_friendlyError(error));
    }
  }

  Future<void> _startOutgoingCall() async {
    PlatformAudioBridge.resumeWebAudio();
    final state = context.read<AppState>();
    final auth = state.currentUser;
    final token = auth?.token ?? '';
    final callerName = (auth?.displayName.isNotEmpty ?? false) ? auth!.displayName : 'You';
    _currentUserIdCache = auth?.userId;

    _setStatus('ringing');

    // 1. Setup local media (camera/mic)
    await _preparePeerConnection();

    // 2. Connect SignalR Hub if credentials available
    if (token.isNotEmpty) {
      try {
        await _connectHub(token);
      } catch (e) {
        debugPrint('SignalR Hub connect notice: $e');
      }
    }

    // 3. Initiate call on SignalR Hub with safe Guid
    final safeCalleeId = _toSafeGuid(widget.remoteUser.id);
    if (hub != null) {
      try {
        final response = _asMap(
          await hub!.invoke(
            'StartCall',
            args: [
              {
                'calleeUserId': safeCalleeId,
                'callerDisplayName': callerName,
                'sourceLanguage': sourceLanguage,
                'targetLanguage': targetLanguage,
                'calleeSourceLanguage': targetLanguage,
                'calleeTargetLanguage': sourceLanguage,
                'isVideo': widget.isVideo,
              },
            ],
          ),
        );
        callSessionId = _stringValue(response, 'callSessionId') ?? 'call-${DateTime.now().millisecondsSinceEpoch}';
        _setStatus('ringing');
      } catch (e) {
        debugPrint('Hub StartCall notice: $e');
        callSessionId ??= 'call-${DateTime.now().millisecondsSinceEpoch}';
        _setStatus('ringing');
      }
    } else {
      callSessionId ??= 'call-${DateTime.now().millisecondsSinceEpoch}';
      _setStatus('ringing');
    }

    // 4. Ringing timeout timer: if callee does not answer within 40s, end call as no answer
    _ringingTimeoutTimer?.cancel();
    _ringingTimeoutTimer = Timer(const Duration(seconds: 40), () {
      if (mounted && (status == 'ringing' || status == 'connecting')) {
        _finishAsEnded('no_answer');
      }
    });
  }

  void _connectCallAsLive() {
    _ringingTimeoutTimer?.cancel();
    _setStatus('live');
    if (_liveMediaStarted) return;
    _liveMediaStarted = true;
    PlatformAudioBridge.resumeWebAudio();
    _applyRemoteAudioRouting();
    PlatformAudioBridge.ensureWebRemoteAudioPlaying();
    try {
      Helper.setSpeakerphoneOn(isSpeakerOn);
    } catch (_) {}
    final allowRawMic = kIsWeb || _voicePreset.isIdentity;
    if (localStream != null) {
      for (final track in localStream!.getAudioTracks()) {
        track.enabled = allowRawMic ? !isMuted : false;
      }
    }
    _syncLanguageUpdate(persistProfile: false);
    _startAudioHealthMonitor();
    final currentUserId = context.read<AppState>().currentUser?.userId ?? '00000000-0000-0000-0000-000000000001';
    if (kIsWeb && localStream != null) {
      WebRtcVoiceHelper.attachAndApplyPreset(
        localStream,
        _voicePreset,
        onPcm16Base64: (pcmBase64) {
          if (!isMuted && _live) {
            _longSequenceCounter++;
            _invokeAudioChunk(currentUserId, pcmBase64, _longSequenceCounter);
          }
        },
      );
    }
    _startAudioStream(currentUserId);
    if (!widget.isIncoming && peerConnection != null) {
      try {
        _sendOffer();
      } catch (e) {
        debugPrint('Send offer notice: $e');
      }
    }
  }

  Future<void> _acceptIncomingCall() async {
    PlatformAudioBridge.resumeWebAudio();
    unawaited(IncomingRingtone.stop());
    audioFeedback.stopRingingBeeps();
    final id = callSessionId ?? 'call-${DateTime.now().millisecondsSinceEpoch}';
    final state = context.read<AppState>();
    final auth = state.currentUser;
    final token = auth?.token ?? '';
    _currentUserIdCache = auth?.userId;

    _setStatus('connecting');
    await _preparePeerConnection();

    if (token.isNotEmpty) {
      try {
        await _connectHub(token);
        await hub?.invoke('AcceptCall', args: <Object>[id]);
      } catch (e) {
        debugPrint('AcceptCall invoke notice: $e');
      }
    }

    _connectCallAsLive();
  }

  Future<void> _rejectIncomingCall() async {
    unawaited(IncomingRingtone.stop());
    audioFeedback.stopRingingBeeps();
    final id = callSessionId;
    if (id != null) {
      final token = context.read<AppState>().currentUser?.token;
      if (token != null) {
        try {
          await _connectHub(token);
          await hub?.invoke('RejectCall', args: <Object>[id]);
        } catch (_) {}
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  String _friendlyError(Object error) {
    final message = error.toString().replaceFirst('Exception: ', '').trim();
    return message.isEmpty ? 'Call failed.' : message;
  }

  Future<void> _connectHub(String token) async {
    if (hub != null) return;

    final connection = signalr.HubConnectionBuilder()
        .withUrl(
          AppConfig.hub('/hubs/calls'),
          options: signalr.HttpConnectionOptions(
            accessTokenFactory: () async => token,
          ),
        )
        .withAutomaticReconnect()
        .build();

    connection.on('CallAccepted', (args) async {
      if (!_matchesCall(args)) return;
      _connectCallAsLive();
    });

    connection.on('CallRejected', (args) {
      if (_matchesCall(args)) _finishAsEnded('rejected');
    });

    connection.on('CallEnded', (args) {
      if (_matchesCall(args)) _finishAsEnded('ended');
    });

    connection.on('ReceiveOffer', (args) async {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;
      if (peerConnection == null) {
        _pendingOffer = map;
        return;
      }
      await _handleOffer(map);
    });

    connection.on('ReceiveAnswer', (args) async {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;
      await peerConnection?.setRemoteDescription(
        RTCSessionDescription(
          _stringValue(map, 'sdp'),
          _stringValue(map, 'type'),
        ),
      );
      _remoteDescriptionSet = true;
      await _flushPendingIceCandidates();
    });

    connection.on('ReceiveIceCandidate', (args) async {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;
      final candidate = RTCIceCandidate(
        _stringValue(map, 'candidate'),
        _stringValue(map, 'sdpMid'),
        _toInt(_value(map, 'sdpMLineIndex')),
      );
      if (peerConnection == null || !_remoteDescriptionSet) {
        _pendingIceCandidates.add(candidate);
        return;
      }
      try {
        await peerConnection!.addCandidate(candidate);
      } catch (e) {
        debugPrint('Add ICE candidate notice: $e');
      }
    });

    // Subtitle event for speech recognition
    connection.on('SpeechRecognized', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;
      final recognized = _stringValue(map, 'recognizedText') ?? '';
      final translated = _stringValue(map, 'translatedText') ?? '';
      final srcLang = _stringValue(map, 'sourceLanguage') ?? '';
      final tgtLang = _stringValue(map, 'targetLanguage') ?? '';
      if (mounted) {
        setState(() {
          if (recognized.isNotEmpty) originalSubtitle = recognized;
          if (translated.isNotEmpty) translatedSubtitle = translated;
          if (srcLang.isNotEmpty) _activeSubtitleSrcLang = srcLang;
          if (tgtLang.isNotEmpty) _activeSubtitleTgtLang = tgtLang;
        });
      }
    });

    // Real-Time Speech-to-Speech translated audio chunk received
    connection.on('TranslatedAudioChunk', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;

      final audioBase64 = _stringValue(map, 'audioData') ?? _stringValue(map, 'audioBase64') ?? '';
      final transText = _stringValue(map, 'subtitle') ?? _stringValue(map, 'translatedSubtitle') ?? '';
      final srcText = _stringValue(map, 'originalSubtitle') ?? '';
      final seq = _toInt(_value(map, 'sequence')) ?? 0;
      final utteranceId = _stringValue(map, 'utteranceId') ?? '';
      final srcLang = _stringValue(map, 'sourceLanguage') ?? '';
      final tgtLang = _stringValue(map, 'targetLanguage') ?? '';
      final audioFormat = _stringValue(map, 'audioFormat') ?? '';
      final remotePresetId = _stringValue(map, 'voicePreset');
      if (remotePresetId != null && remotePresetId.isNotEmpty) {
        final p = RealtimeVoiceChangerService.byId(remotePresetId);
        _remoteVoicePreset = p;
        playbackQueue.setVoicePreset(p);
      }

      _handleTranslatedSpeechOutput(
        audioBase64: audioBase64,
        transText: transText,
        srcText: srcText,
        seq: seq,
        utteranceId: utteranceId,
        srcLang: srcLang,
        tgtLang: tgtLang,
        audioFormat: audioFormat,
      );
    });

    connection.on('VoicePresetUpdated', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;
      final presetId = _stringValue(map, 'voicePreset');
      if (presetId != null && presetId.isNotEmpty) {
        final preset = RealtimeVoiceChangerService.byId(presetId);
        if (mounted) {
          setState(() {
            _remoteVoicePreset = preset;
          });
        } else {
          _remoteVoicePreset = preset;
        }
        playbackQueue.setVoicePreset(preset);
      }
    });

    // Backward-compatible TranslationReceived handler (deduplicated against TranslatedAudioChunk)
    connection.on('TranslationReceived', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;
      final transText = _stringValue(map, 'translatedText') ?? '';
      final audioBase64 = _stringValue(map, 'translatedAudioBase64') ?? '';
      final srcText = _stringValue(map, 'sourceText') ?? '';
      final seq = _toInt(_value(map, 'sequence')) ?? 0;
      final srcLang = _stringValue(map, 'sourceLanguage') ?? '';
      final tgtLang = _stringValue(map, 'targetLanguage') ?? '';

      _handleTranslatedSpeechOutput(
        audioBase64: audioBase64,
        transText: transText,
        srcText: srcText,
        seq: seq,
        srcLang: srcLang,
        tgtLang: tgtLang,
      );
    });

    // Translation status changed (translating, speaking, idle, error)
    connection.on('TranslationStatusChanged', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;
      final st = _stringValue(map, 'status') ?? 'idle';
      final msg = _stringValue(map, 'message') ?? '';
      if (mounted) {
        setState(() {
          translationState = st;
          if (msg.isNotEmpty) statusMessage = msg;
        });
      }
    });

    connection.on('SpeechStarted', (args) {
      if (mounted) setState(() => isRemoteSpeaking = true);
    });

    connection.on('SpeechEnded', (args) {
      if (mounted) setState(() => isRemoteSpeaking = false);
    });

    connection.on('RemoteMuteChanged', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map) || !mounted) return;
      final muted = map['isMuted'] == true || map['IsMuted'] == true;
      setState(() => _isRemoteMuted = muted);
    });

    connection.on('CallHoldChanged', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map) || !mounted) return;
      final hold = map['isOnHold'] == true || map['IsOnHold'] == true;
      setState(() => _isRemoteOnHold = hold);
    });

    connection.on('CallUpgradedToVideo', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map) || !mounted) return;
      if (!_isVideoCall) {
        _upgradeAudioToVideo(notifyPeer: false);
      }
    });

    // Interruption handling: instantly discard playing audio if remote user speaks again
    connection.on('ClearAudioPlayback', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;
      playbackQueue.clear();
    });

    connection.on('RemoteLanguageUpdated', (args) {
      final map = _firstMap(args);
      if (!_isCurrentCall(map)) return;
      final remoteSpeakingLang = _stringValue(map, 'sourceLanguage');
      if (remoteSpeakingLang != null && remoteSpeakingLang.isNotEmpty && mounted) {
        final info = LanguageConfig.resolve(remoteSpeakingLang);
        setState(() {
          statusMessage = 'Partner speaking in ${info.flagEmoji} ${info.displayName}';
          if (!_userManuallySetLanguageInCall) {
            if (info.code != sourceLanguage && (targetLanguage == 'en-US' || _live)) {
              targetLanguage = info.code;
            }
          }
        });
        _applyRemoteAudioRouting();
      }
    });

    connection.onclose(({error}) => _finishAsEnded('ended'));
    hub = connection;
    await connection.start();
  }

  Future<void> _preparePeerConnection() async {
    try {
      final mic = await Permission.microphone.request();
      if (!mic.isGranted && mic.isPermanentlyDenied) {
        debugPrint('Microphone permission permanently denied');
      }
    } catch (e) {
      debugPrint('Microphone permission request skipped: $e');
    }

    if (_isVideoCall) {
      try {
        final cam = await Permission.camera.request();
        if (!cam.isGranted && cam.isPermanentlyDenied) {
          debugPrint('Camera permission permanently denied');
        }
      } catch (e) {
        debugPrint('Camera permission request skipped: $e');
      }
    }

    await _renderersReady;

    final mediaConstraints = {
      'audio': {'echoCancellation': true, 'noiseSuppression': true},
      'video': _isVideoCall
          ? (kIsWeb
              ? {
                  'facingMode': isFrontCamera ? 'user' : 'environment',
                  'width': {'ideal': 1280},
                  'height': {'ideal': 720},
                  'frameRate': {'ideal': 30},
                }
              : {
                  'facingMode': isFrontCamera ? 'user' : 'environment',
                  'mandatory': {
                    'minWidth': '640',
                    'minHeight': '480',
                    'minFrameRate': '24',
                  },
                })
          : false,
    };

    try {
      localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
    } catch (e) {
      debugPrint('Primary getUserMedia notice: $e');
      try {
        localStream = await navigator.mediaDevices.getUserMedia({
          'audio': true,
          'video': _isVideoCall,
        });
      } catch (e2) {
        debugPrint('Fallback getUserMedia notice: $e2');
        if (_isVideoCall) {
          try {
            localStream = await navigator.mediaDevices.getUserMedia({
              'audio': true,
              'video': false,
            });
          } catch (e3) {
            debugPrint('Audio-only getUserMedia notice: $e3');
          }
        }
      }
    }

    if (localStream != null && localStream!.getAudioTracks().isNotEmpty) {
      _micUnavailable = false;
      if (_isVideoCall && localStream!.getVideoTracks().isNotEmpty) {
        localRenderer.srcObject = localStream;
      }
      if (kIsWeb) {
        final uid = _currentUserIdCache ?? '00000000-0000-0000-0000-000000000001';
        WebRtcVoiceHelper.attachAndApplyPreset(
          localStream,
          _voicePreset,
          onPcm16Base64: (pcmBase64) {
            if (!isMuted && _live) {
              _longSequenceCounter++;
              _invokeAudioChunk(uid, pcmBase64, _longSequenceCounter);
            }
          },
        );
      }
      if (mounted) setState(() {});
    } else {
      _micUnavailable = true;
      if (mounted) setState(() {});
    }

    try {
      final peer = await createPeerConnection(WebRtcVoiceHelper.standardIceConfig);

      peer.onIceCandidate = (candidate) {
        final id = callSessionId;
        if (id == null || candidate.candidate == null) return;
        hub?.invoke(
          'SendIceCandidate',
          args: [
            {
              'callSessionId': id,
              'candidate': candidate.candidate,
              'sdpMid': candidate.sdpMid,
              'sdpMLineIndex': candidate.sdpMLineIndex,
            },
          ],
        );
      };

      peer.onIceConnectionState = (iceState) {
        debugPrint('WebRTC ICE connection state: $iceState');
        if (iceState == RTCIceConnectionState.RTCIceConnectionStateConnected ||
            iceState == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
          PlatformAudioBridge.ensureWebRemoteAudioPlaying();
        }
        if (iceState == RTCIceConnectionState.RTCIceConnectionStateFailed &&
            !widget.isIncoming &&
            !_iceRestartAttempted) {
          _iceRestartAttempted = true;
          try {
            peer.restartIce();
            unawaited(_sendOffer());
          } catch (e) {
            debugPrint('ICE restart notice: $e');
          }
        }
      };

      peer.onTrack = (event) async {
        if (event.track.kind == 'audio') {
          event.track.enabled = true;
        }
        if (event.streams.isNotEmpty) {
          remoteStream = event.streams[0];
        } else {
          remoteStream ??= await createLocalMediaStream('remote_${callSessionId ?? "call"}');
          await remoteStream!.addTrack(event.track);
        }
        remoteRenderer.srcObject = remoteStream;
        _applyRemoteAudioRouting();
        PlatformAudioBridge.ensureWebRemoteAudioPlaying();
        Future.delayed(const Duration(milliseconds: 180), () {
          if (!mounted) return;
          PlatformAudioBridge.ensureWebRemoteAudioPlaying();
          if (kIsWeb) {
            final blocked = PlatformAudioBridge.isWebAudioPlaybackBlocked();
            if (blocked != _isWebAudioBlocked) {
              setState(() => _isWebAudioBlocked = blocked);
            }
          }
        });
        try {
          Helper.setSpeakerphoneOn(isSpeakerOn);
        } catch (_) {}
        event.track.onUnMute = () {
          PlatformAudioBridge.ensureWebRemoteAudioPlaying();
          if (mounted) setState(() {});
        };
        if (mounted) setState(() {});
      };

      if (localStream != null) {
        for (final track in localStream!.getTracks()) {
          await peer.addTrack(track, localStream!);
        }
        await WebRtcVoiceHelper.syncPeersAudioTracks(
          [peer],
          localStream,
          preset: _voicePreset,
          isMuted: isMuted,
        );
      } else {
        try {
          await peer.addTransceiver(
            kind: RTCRtpMediaType.RTCRtpMediaTypeAudio,
            init: RTCRtpTransceiverInit(direction: TransceiverDirection.RecvOnly),
          );
        } catch (e) {
          debugPrint('RecvOnly audio transceiver notice: $e');
        }
      }

      peerConnection = peer;
      final earlyOffer = _pendingOffer;
      if (earlyOffer != null) {
        _pendingOffer = null;
        await _handleOffer(earlyOffer);
      }
    } catch (e) {
      debugPrint('Peer connection setup notice: $e');
    }
  }

  Future<void> _sendOffer() async {
    if (peerConnection == null) return;
    try {
      final offerConstraints = {
        'offerToReceiveAudio': 1,
        'offerToReceiveVideo': _isVideoCall ? 1 : 0,
      };
      final offer = await peerConnection!.createOffer(offerConstraints);
      await peerConnection!.setLocalDescription(offer);
      final id = callSessionId;
      if (id != null && hub != null) {
        await hub!.invoke(
          'SendOffer',
          args: [
            {'callSessionId': id, 'type': offer.type, 'sdp': offer.sdp},
          ],
        );
      }
    } catch (e) {
      debugPrint('Send offer error: $e');
    }
  }

  Future<void> _flushPendingIceCandidates() async {
    if (peerConnection == null || !_remoteDescriptionSet || _pendingIceCandidates.isEmpty) {
      return;
    }
    final pending = List<RTCIceCandidate>.from(_pendingIceCandidates);
    _pendingIceCandidates.clear();
    for (final candidate in pending) {
      try {
        await peerConnection!.addCandidate(candidate);
      } catch (e) {
        debugPrint('Flush ICE candidate notice: $e');
      }
    }
  }

  Future<void> _handleOffer(Map<Object?, Object?> map) async {
    if (peerConnection == null) return;
    try {
      final sdp = _stringValue(map, 'sdp');
      if (sdp != null && sdp.contains('m=video') && !_isVideoCall) {
        _isVideoCall = true;
        if (mounted) setState(() {});
      }
      await peerConnection!.setRemoteDescription(
        RTCSessionDescription(
          sdp,
          _stringValue(map, 'type'),
        ),
      );
      _remoteDescriptionSet = true;
      await _flushPendingIceCandidates();
      final answerConstraints = {
        'offerToReceiveAudio': 1,
        'offerToReceiveVideo': _isVideoCall ? 1 : 0,
      };
      final answer = await peerConnection!.createAnswer(answerConstraints);
      await peerConnection!.setLocalDescription(answer);
      final id = callSessionId;
      if (id != null && hub != null) {
        await hub!.invoke(
          'SendAnswer',
          args: [
            {
              'callSessionId': id,
              'type': answer.type,
              'sdp': answer.sdp,
            },
          ],
        );
      }
      _setStatus('live');
    } catch (e) {
      debugPrint('Handle offer error: $e');
    }
  }

  Future<void> _startAudioStream(String userId) async {
    if (kIsWeb) {
      // On Web, SkayHighAudio.attachVoiceChanger captures clean 16kHz PCM16 directly via Web Audio.
      return;
    }
    try {
      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _sampleRate,
          numChannels: _channels,
          echoCancel: true,
          noiseSuppress: true,
          streamBufferSize: 4096,
        ),
      );

      audioSubscription = stream.listen((bytes) {
        // Run Voice Activity Detection (VAD) & Echo Guard
        final isSpeaking = clientVad.isSpeaking(bytes);
        if (isSpeaking != isLocalSpeaking && mounted) {
          setState(() => isLocalSpeaking = isSpeaking);
          final id = callSessionId;
          if (id != null && hub != null) {
            if (isSpeaking) {
              hub?.invoke('SpeechStarted', args: <Object>[id]);
            } else {
              hub?.invoke('SpeechEnded', args: <Object>[id]);
            }
          }
        }

        if (isMuted) return;

        audioBuffer.add(bytes);
        final targetSize = (_sampleRate * _channels * _bytesPerSample * _chunkMilliseconds / 1000).round();

        while (audioBuffer.length >= targetSize) {
          final allBytes = audioBuffer.takeBytes();
          final chunk = Uint8List.sublistView(allBytes, 0, targetSize);

          // Only send if speech energy is present
          if (clientVad.calculateRms(chunk) >= 0.004) {
            _longSequenceCounter++;
            _sendAudioChunk(userId, chunk, _longSequenceCounter);
          }

          if (allBytes.length > targetSize) {
            audioBuffer.add(Uint8List.sublistView(allBytes, targetSize));
          }
        }
      });
    } catch (e) {
      debugPrint('Audio stream recorder unavailable on this platform/device: $e');
      if (mounted) {
        setState(() {
          isLocalSpeaking = false;
          statusMessage = 'WebRTC voice connected (PCM AI stream unavailable on this browser)';
        });
      }
    }
  }

  void _openCallLanguageSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetModalCtx) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeaderBanner(),
                const SizedBox(height: 12),
                _buildLanguageSelectorPanel(onUpdated: () => setSheetState(() {})),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF38BDF8),
                      foregroundColor: const Color(0xFF0F172A),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => Navigator.of(sheetModalCtx).pop(),
                    child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openCallVoiceChangerSheet() async {
    final chosen = await showVoiceChangerModal(
      context,
      currentPreset: _voicePreset,
      onPreviewAudio: (preset) async {
        playbackQueue.setVoicePreset(preset);
        final sampleWav = RealtimeVoiceChangerService.generateSampleVoiceWave(
          durationMs: 750,
          preset: preset,
        );
        await playbackQueue.playSampleBytes(sampleWav);
      },
    );
    if (chosen != null && mounted) {
      WebRtcVoiceHelper.attachAndApplyPreset(localStream, chosen);
      await WebRtcVoiceHelper.syncPeersAudioTracks(
        [peerConnection],
        localStream,
        preset: chosen,
        isMuted: isMuted,
      );
      setState(() {
        _voicePreset = chosen;
        statusMessage = chosen.isIdentity
            ? 'Normal voice restored'
            : 'Voice Effect Active: ${chosen.name} (Live peer voice changed)';
      });
      playbackQueue.setVoicePreset(_remoteVoicePreset);

      final id = callSessionId;
      if (id != null && hub != null) {
        try {
          await hub?.invoke('UpdateVoicePreset', args: <Object>[id, chosen.id]);
        } catch (_) {}
      }
    }
  }

  void _sendAudioChunk(String userId, Uint8List chunk, int seq) {
    // Always send clean 16kHz PCM16 for accurate STT & Gemini Live speech recognition;
    // voicePreset is transmitted alongside so backend TTS and recipient playback apply the FX.
    _invokeAudioChunk(userId, base64Encode(chunk), seq);
  }

  void _invokeAudioChunk(String userId, String audioBase64, int seq) {
    final id = callSessionId;
    if (!_isValidCallGuid(id) || hub == null) return;

    final state = mounted ? context.read<AppState>() : null;
    final currentAuth = state?.currentUser;
    final effectiveSenderId = (currentAuth?.userId.isNotEmpty == true)
        ? currentAuth!.userId
        : ((_currentUserIdCache?.isNotEmpty == true) ? _currentUserIdCache! : userId);

    final chunkPayload = {
      'callSessionId': id!,
      'senderUserId': effectiveSenderId,
      'sourceLanguage': sourceLanguage,
      'targetLanguage': targetLanguage,
      'audioBase64': audioBase64,
      'sequence': seq,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'audioFormat': 'pcm16',
      'voicePreset': _voicePreset.id,
    };

    if (_pendingOutgoingAudioChunks.length >= 2) {
      _pendingOutgoingAudioChunks.removeAt(0);
    }
    _pendingOutgoingAudioChunks.add(chunkPayload);
    _drainOutgoingAudioQueue();
  }

  void _drainOutgoingAudioQueue() {
    if (_inFlightAudioChunks >= 2 || _pendingOutgoingAudioChunks.isEmpty || hub == null) return;
    final payload = _pendingOutgoingAudioChunks.removeAt(0);
    _inFlightAudioChunks++;

    try {
      unawaited(
        Future<void>.sync(
          () => hub!.invoke('SendAudioChunk', args: [payload]),
        ).catchError((Object e) {
          debugPrint('[CallScreen] SendAudioChunk failed: $e');
        }).whenComplete(() {
          _inFlightAudioChunks--;
          if (_inFlightAudioChunks < 0) _inFlightAudioChunks = 0;
          _drainOutgoingAudioQueue();
        }),
      );
    } catch (e) {
      _inFlightAudioChunks--;
      if (_inFlightAudioChunks < 0) _inFlightAudioChunks = 0;
      debugPrint('[CallScreen] SendAudioChunk dispatch error: $e');
      _drainOutgoingAudioQueue();
    }
  }

  void _toggleMute() {
    PlatformAudioBridge.resumeWebAudio();
    final newMuteState = !isMuted;
    if (localStream != null) {
      final allowRawMic = kIsWeb || _voicePreset.isIdentity;
      for (final track in localStream!.getAudioTracks()) {
        track.enabled = allowRawMic ? !newMuteState : false;
      }
    }
    setState(() => isMuted = newMuteState);
    final id = callSessionId;
    if (id != null && hub != null) {
      try {
        hub?.invoke('MuteMicrophone', args: <Object>[id, newMuteState]);
      } catch (_) {}
    }
  }

  void _handleTranslatedSpeechOutput({
    required String audioBase64,
    required String transText,
    required String srcText,
    required int seq,
    String utteranceId = '',
    String srcLang = '',
    String tgtLang = '',
    String audioFormat = '',
  }) {
    final dedupKey = '$seq|$transText';
    if (_handledTranslationKeys.contains(dedupKey)) {
      return;
    }
    _handledTranslationKeys.add(dedupKey);
    if (_handledTranslationKeys.length > 200) {
      _handledTranslationKeys.clear();
    }

    if (mounted) {
      setState(() {
        if (transText.isNotEmpty) translatedSubtitle = transText;
        if (srcText.isNotEmpty) originalSubtitle = srcText;
        if (srcLang.isNotEmpty) _activeSubtitleSrcLang = srcLang;
        if (tgtLang.isNotEmpty) _activeSubtitleTgtLang = tgtLang;
      });
    }

    final isSyntheticTone = audioFormat.toLowerCase() == 'synthetic-wav' ||
        audioBase64.isEmpty ||
        audioBase64.length == 51260 ||
        _isSyntheticHarmonicWav(audioBase64);

    if (isSyntheticTone) {
      if (isSpeakerOn && transText.isNotEmpty) {
        final pitch = _remoteVoicePreset.isIdentity
            ? 1.0
            : (1.0 + _remoteVoicePreset.pitchSemitones * 0.05).clamp(0.55, 1.85);
        unawaited(PlatformAudioBridge.speakText(
          transText,
          langCode: tgtLang.isNotEmpty ? tgtLang : targetLanguage,
          pitch: pitch,
          rate: _remoteVoicePreset.playbackRate,
        ));
      }
      return;
    }

    playbackQueue.enqueueChunk(AudioChunkItem(
      utteranceId: utteranceId,
      longSequence: seq,
      audioBase64: audioBase64,
      text: transText,
      sourceText: srcText,
      sourceLanguage: srcLang,
      targetLanguage: tgtLang,
    ));
  }

  /// Detects synthetic sine-wave fallback WAVs generated when Cloud TTS credentials are unset.
  bool _isSyntheticHarmonicWav(String audioBase64) {
    if (audioBase64.length < 80) return false;
    try {
      final headerBytes = base64Decode(audioBase64.substring(0, 64));
      if (headerBytes.length < 48) return false;
      // RIFF....WAVEfmt  at 16kHz 16-bit mono, where GenerateNaturalSpeechWav starts with samples [0, 2]
      final isRiff16k = headerBytes[0] == 0x52 &&
          headerBytes[1] == 0x49 &&
          headerBytes[8] == 0x57 &&
          headerBytes[9] == 0x41 &&
          headerBytes[24] == 0x80 &&
          headerBytes[25] == 0x3E;
      if (!isRiff16k) return false;
      return headerBytes[44] == 0x00 &&
          headerBytes[45] == 0x00 &&
          headerBytes[46] == 0x02 &&
          headerBytes[47] == 0x00;
    } catch (_) {
      return false;
    }
  }

  void _toggleSpeaker() {
    PlatformAudioBridge.resumeWebAudio();
    final newSpeakerState = !isSpeakerOn;
    setState(() => isSpeakerOn = newSpeakerState);
    _applyRemoteAudioRouting();
    PlatformAudioBridge.ensureWebRemoteAudioPlaying();
    try {
      Helper.setSpeakerphoneOn(newSpeakerState);
    } catch (_) {}
  }

  void _toggleCamera() {
    if (!_isVideoCall) return;
    final newCamState = !isCameraOn;
    if (localStream != null) {
      for (final track in localStream!.getVideoTracks()) {
        track.enabled = newCamState;
      }
    }
    setState(() => isCameraOn = newCamState);
  }

  Future<void> _switchCamera() async {
    if (!_isVideoCall) return;
    if (!kIsWeb && localStream != null) {
      final videoTracks = localStream!.getVideoTracks();
      if (videoTracks.isNotEmpty) {
        try {
          await Helper.switchCamera(videoTracks.first);
        } catch (e) {
          debugPrint('Switch camera error: $e');
        }
      }
    }
    setState(() => isFrontCamera = !isFrontCamera);
  }

  void _toggleHold() {
    final nextHold = !_isOnHold;
    setState(() => _isOnHold = nextHold);
    for (final t in localStream?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !nextHold && !isMuted;
    }
    for (final t in remoteStream?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !nextHold && !_shouldMuteRawRemoteAudio;
    }
    final id = callSessionId;
    if (id != null && hub != null) {
      try {
        hub!.invoke('ToggleCallHold', args: <Object>[id, nextHold]);
      } catch (_) {}
    }
  }

  Future<void> _upgradeAudioToVideo({bool notifyPeer = true}) async {
    setState(() {
      _isVideoCall = true;
      isCameraOn = true;
    });
    if (notifyPeer && callSessionId != null && hub != null) {
      try {
        hub!.invoke('UpgradeCallToVideo', args: <Object>[callSessionId!]);
      } catch (_) {}
    }
    try {
      final vidStream = await navigator.mediaDevices.getUserMedia({'video': true, 'audio': false});
      final vTracks = vidStream.getVideoTracks();
      if (vTracks.isNotEmpty) {
        localStream ??= vidStream;
        if (localStream != vidStream) {
          await localStream!.addTrack(vTracks.first);
        }
        await peerConnection?.addTrack(vTracks.first, localStream!);
        localRenderer.srcObject = localStream;
        if (mounted) setState(() {});
      }
    } catch (_) {}
  }

  void _upgradeToGroupCall() {
    final code = callSessionId ?? 'grp-${DateTime.now().millisecondsSinceEpoch}';
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _isVideoCall
            ? VideoRoomScreen(roomName: 'Group Call (${widget.remoteUser.displayName})', roomId: code)
            : VoiceRoomScreen(roomName: 'Group Call (${widget.remoteUser.displayName})', roomId: code),
      ),
    );
  }

  void _openInCallChatSheet() {
    final msgCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (sCtx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(sCtx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('In-Call Messages', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: _inCallMessages.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Send a quick message or link while on the call.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: _inCallMessages.length,
                        itemBuilder: (_, idx) {
                          final m = _inCallMessages[idx];
                          return ListTile(
                            dense: true,
                            title: Text(m['sender'] ?? 'You', style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold)),
                            subtitle: Text(m['text'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 13)),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: msgCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Message ${widget.remoteUser.displayName}...',
                        hintStyle: const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: const Color(0xFF1E293B),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () {
                      final text = msgCtrl.text.trim();
                      if (text.isEmpty) return;
                      msgCtrl.clear();
                      setSheetState(() {
                        _inCallMessages.add({'sender': 'You', 'text': text});
                      });
                      final token = context.read<AppState>().currentUser?.token ?? '';
                      if (token.isNotEmpty && !token.startsWith('demo-')) {
                        context.read<AppState>().api.sendDirectChatMessage(
                              token,
                              recipientUserId: widget.remoteUser.id,
                              recipientPhone: widget.remoteUser.phoneNumber,
                              message: text,
                            );
                      }
                    },
                    icon: const Icon(Icons.send_rounded, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(msgCtrl.dispose);
  }

  Future<void> _endCall() async {
    _ringingTimeoutTimer?.cancel();
    _speechInactivityTimer?.cancel();
    _fallbackVoiceTimer?.cancel();
    _durationTimer?.cancel();
    audioFeedback.stopRingingBeeps();
    final id = callSessionId;
    final appState = mounted ? context.read<AppState>() : null;
    final token = appState?.currentUser?.token;
    if (id != null) {
      if (hub != null) {
        try {
          if (status == 'ringing' || status == 'connecting') {
            await hub?.invoke('RejectCall', args: <Object>[id]);
          } else {
            await hub?.invoke('EndCall', args: <Object>[id]);
          }
        } catch (_) {}
      }
      if (token != null && appState != null) {
        try {
          await appState.api.endCall(token, id);
        } catch (_) {}
      }
    }
    await _closeMedia();
    if (mounted) {
      _setStatus('ended');
      Navigator.of(context).maybePop();
    }
  }

  void _startAudioHealthMonitor() {
    _audioHealthTimer?.cancel();
    if (!kIsWeb) return;
    _audioHealthTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_live) return;
      PlatformAudioBridge.ensureWebRemoteAudioPlaying();
      final blocked = PlatformAudioBridge.isWebAudioPlaybackBlocked();
      if (blocked != _isWebAudioBlocked) {
        setState(() => _isWebAudioBlocked = blocked);
      }
    });
  }

  Future<void> _retryLocalMicrophone() async {
    PlatformAudioBridge.resumeWebAudio();
    try {
      MediaStream? fresh;
      try {
        fresh = await navigator.mediaDevices.getUserMedia({
          'audio': {'echoCancellation': true, 'noiseSuppression': true},
          'video': false,
        });
      } catch (_) {
        fresh = await navigator.mediaDevices.getUserMedia({'audio': true, 'video': false});
      }
      final tracks = fresh.getAudioTracks();
      if (tracks.isEmpty) return;

      localStream ??= fresh;
      if (localStream != fresh) {
        for (final t in tracks) {
          await localStream!.addTrack(t);
        }
      }

      final uid = _currentUserIdCache ?? '00000000-0000-0000-0000-000000000001';
      if (kIsWeb) {
        WebRtcVoiceHelper.attachAndApplyPreset(
          localStream,
          _voicePreset,
          onPcm16Base64: (pcmBase64) {
            if (!isMuted && _live) {
              _longSequenceCounter++;
              _invokeAudioChunk(uid, pcmBase64, _longSequenceCounter);
            }
          },
        );
      }

      if (peerConnection != null) {
        final senders = await peerConnection!.getSenders();
        final existingAudioSender = senders.where((s) => s.track?.kind == 'audio').firstOrNull;
        if (existingAudioSender != null) {
          await existingAudioSender.replaceTrack(tracks.first);
        } else {
          await peerConnection!.addTrack(tracks.first, localStream!);
        }
        await WebRtcVoiceHelper.syncPeersAudioTracks(
          [peerConnection],
          localStream,
          preset: _voicePreset,
          isMuted: isMuted,
        );
        await _sendOffer();
      }
      if (mounted) {
        setState(() => _micUnavailable = false);
      }
    } catch (e) {
      debugPrint('Retry mic error: $e');
    }
  }

  Future<void> _closeMedia() async {
    _ringingTimeoutTimer?.cancel();
    _speechInactivityTimer?.cancel();
    _fallbackVoiceTimer?.cancel();
    _audioHealthTimer?.cancel();
    _durationTimer?.cancel();
    await audioSubscription?.cancel();
    audioSubscription = null;
    audioBuffer.clear();
    playbackQueue.clear();
    _pendingOutgoingAudioChunks.clear();

    try {
      if (await recorder.isRecording()) {
        await recorder.stop();
      }
    } catch (_) {}

    try {
      localStream?.getTracks().forEach((track) => track.stop());
      remoteStream?.getTracks().forEach((track) => track.stop());
      await peerConnection?.close();
      await hub?.stop();
    } catch (_) {}
    audioFeedback.stopRingingBeeps();
    unawaited(IncomingRingtone.stop());
    PlatformAudioBridge.detachWebVoiceChanger();

    localStream = null;
    remoteStream = null;
    peerConnection = null;
    hub = null;
    _liveMediaStarted = false;
    _remoteDescriptionSet = false;
    _iceRestartAttempted = false;
    _pendingOffer = null;
    _pendingIceCandidates.clear();
  }

  void _finishAsEnded(String nextStatus) {
    _ringingTimeoutTimer?.cancel();
    _speechInactivityTimer?.cancel();
    _fallbackVoiceTimer?.cancel();
    _durationTimer?.cancel();
    audioFeedback.stopRingingBeeps();
    _closeMedia();
    if (mounted) {
      _setStatus(nextStatus);
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
  }

  void _setStatus(String nextStatus) {
    final wasLive = status == 'live';
    setState(() => status = nextStatus);

    if (nextStatus == 'ringing') {
      unawaited(audioFeedback.startRingingBeeps());
    } else {
      audioFeedback.stopRingingBeeps();
    }

    if (!wasLive && nextStatus == 'live') {
      _startDurationTimer();
      unawaited(audioFeedback.playConnected());
    }
  }

  bool _matchesCall(List<Object?>? args) => _isCurrentCall(_firstMap(args));

  bool _isCurrentCall(Map<Object?, Object?> map) {
    final incoming = _stringValue(map, 'callSessionId');
    if (incoming == null || callSessionId == null) return false;
    return incoming.trim().toLowerCase() == callSessionId!.trim().toLowerCase();
  }

  Map<Object?, Object?> _firstMap(List<Object?>? args) => _asMap(args?.firstOrNull);

  Map<Object?, Object?> _asMap(Object? value) {
    if (value is Map) return Map<Object?, Object?>.from(value);
    return {};
  }

  String? _stringValue(Map<Object?, Object?> map, String key) {
    final value = _value(map, key);
    return value?.toString();
  }

  Object? _value(Map<Object?, Object?> map, String key) {
    if (key.isEmpty) return null;
    final exact = map[key];
    if (exact != null) return exact;

    final pascalKey = key[0].toUpperCase() + key.substring(1);
    final pascal = map[pascalKey];
    if (pascal != null) return pascal;

    final lowerKey = key.toLowerCase();
    for (final entry in map.entries) {
      if (entry.key?.toString().toLowerCase() == lowerKey) {
        return entry.value;
      }
    }
    return null;
  }

  int? _toInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
