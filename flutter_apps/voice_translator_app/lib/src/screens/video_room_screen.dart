import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../services/group_conference_service.dart';
import '../services/platform_audio_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/group_call_sheets.dart';
import '../widgets/voice_changer_sheet.dart';

class VideoRoomScreen extends StatefulWidget {
  final String roomName;
  final String? roomId;

  const VideoRoomScreen({
    super.key,
    this.roomName = 'Video Conference',
    this.roomId,
  });

  @override
  State<VideoRoomScreen> createState() => _VideoRoomScreenState();
}

class _VideoRoomScreenState extends State<VideoRoomScreen> {
  GroupConferenceService? _conference;
  final TextEditingController _speechInputController = TextEditingController();
  String? _fullScreenUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_conference == null) {
      final appState = Provider.of<AppState>(context, listen: false);
      final user = appState.currentUser;
      final svc = GroupConferenceService(
        api: appState.api,
        token: user?.token ?? '',
        myUserId: user?.userId ?? 'local-${DateTime.now().millisecondsSinceEpoch}',
        myDisplayName: user?.displayName ?? 'Host',
        roomName: widget.roomName,
        roomIdOrCode: widget.roomId ?? widget.roomName,
        isVideoRoom: true,
        initialLanguageCode: user?.preferredSourceLanguage ?? 'bn-BD',
      );
      _conference = svc;
      svc.connect();
    }
  }

  @override
  void dispose() {
    _speechInputController.dispose();
    _conference?.dispose();
    super.dispose();
  }

  Future<void> _openLanguagePicker(GroupConferenceService conf) async {
    await showGroupLanguagePickerSheet(context, conf);
  }

  Future<void> _sendSpeechText(GroupConferenceService conf) async {
    final text = _speechInputController.text.trim();
    if (text.isEmpty) return;
    _speechInputController.clear();
    await conf.speakAndBroadcast(text);
  }

  @override
  Widget build(BuildContext context) {
    final conf = _conference!;

    return AnimatedBuilder(
      animation: conf,
      builder: (context, _) {
        final participants = conf.participants;

        return Scaffold(
          backgroundColor: AppTheme.cosmicBackground,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.roomName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const Text(
                  'Multi-Country Video Conference',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white54, fontSize: 10.5),
                ),
              ],
            ),
            actions: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(conf.formattedElapsed, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.liveRed,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'LIVE',
                      style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.people_alt_outlined, color: Colors.white70, size: 14),
                  const SizedBox(width: 2),
                  Text('${participants.length}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  IconButton(
                    tooltip: _fullScreenUserId != null ? 'Exit Full Screen' : 'Full Screen',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () {
                      PlatformAudioBridge.toggleWebFullscreen();
                      if (_fullScreenUserId != null) {
                        setState(() => _fullScreenUserId = null);
                      } else if (participants.isNotEmpty) {
                        final target = participants.firstWhere(
                          (p) => !p.isSelf,
                          orElse: () => participants.first,
                        );
                        setState(() => _fullScreenUserId = target.userId);
                      }
                    },
                    icon: Icon(
                      _fullScreenUserId != null ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Add People',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => showAddParticipantsSheet(context, conf),
                    icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 19),
                  ),
                  IconButton(
                    tooltip: 'Voice Effects',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () async {
                      final chosen = await showVoiceChangerModal(
                        context,
                        currentPreset: conf.voicePreset,
                      );
                      if (chosen != null) {
                        unawaited(conf.setVoicePreset(chosen));
                      }
                    },
                    icon: const Icon(Icons.auto_fix_high_rounded, color: Colors.amberAccent, size: 19),
                  ),
                ],
              ),
            ],
          ),
          body: _fullScreenUserId != null
              ? _buildFullScreenParticipantView(conf, participants)
              : SafeArea(
            child: Column(
              children: [
                // My Country Language Selector & Active Voice Effect Pill
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => _openLanguagePicker(conf),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 185),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: const Color(0xFF7F32FF).withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFA855F7)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(conf.myLanguage.flagEmoji, style: const TextStyle(fontSize: 14)),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    conf.myLanguage.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(Icons.swap_horiz_rounded, color: Colors.white70, size: 14),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        VoiceChangerBadgePill(
                          preset: conf.voicePreset,
                          compact: true,
                          onTap: () async {
                            final chosen = await showVoiceChangerModal(
                              context,
                              currentPreset: conf.voicePreset,
                            );
                            if (chosen != null) {
                              unawaited(conf.setVoicePreset(chosen));
                            }
                          },
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: conf.autoSpeakTranslations ? 'Auto-Voice ON' : 'Auto-Voice OFF',
                          padding: const EdgeInsets.all(6),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          style: IconButton.styleFrom(
                            backgroundColor: conf.autoSpeakTranslations ? AppTheme.onlineGreen.withValues(alpha: 0.28) : Colors.white12,
                          ),
                          onPressed: conf.toggleAutoSpeakTranslations,
                          icon: Icon(
                            conf.autoSpeakTranslations ? Icons.record_voice_over : Icons.voice_over_off,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: conf.muteOriginalDuringTranslation ? 'AI Voice Only' : 'Original + AI',
                          padding: const EdgeInsets.all(6),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          style: IconButton.styleFrom(
                            backgroundColor: conf.muteOriginalDuringTranslation
                                ? const Color(0xFF0284C7).withValues(alpha: 0.45)
                                : Colors.white12,
                          ),
                          onPressed: conf.toggleMuteOriginalDuringTranslation,
                          icon: Icon(
                            conf.muteOriginalDuringTranslation ? Icons.translate : Icons.hearing,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Video Grid
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                    child: GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: participants.length <= 2 ? 2 : 3,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 0.9,
                      ),
                      itemCount: participants.length,
                      itemBuilder: (_, index) => _buildVideoTile(conf, participants[index]),
                    ),
                  ),
                ),

                // Live Translated Subtitles Feed
                Expanded(
                  flex: 4,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.cosmicCardBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.cosmicCardBorder),
                    ),
                    child: conf.captions.isEmpty
                        ? Center(
                            child: Text(
                              'Tap Live Translate Mic or type below in ${conf.myLanguage.flagEmoji} ${conf.myLanguage.nativeName} for instant multi-country conference translation.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white60, fontSize: 12),
                            ),
                          )
                        : ListView.separated(
                            reverse: true,
                            itemCount: conf.captions.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 6),
                            itemBuilder: (_, idx) {
                              final c = conf.captions[idx];
                              return Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${c.sourceLangInfo.flagEmoji} ${c.senderName} → ${c.targetLangInfo.flagEmoji}: ',
                                      style: const TextStyle(color: AppTheme.onlineGreen, fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                    TextSpan(
                                      text: c.translatedText,
                                      style: const TextStyle(color: Colors.white, fontSize: 13),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ),

                // Quick Multi-Language Speech Input Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _speechInputController,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          onSubmitted: (_) => _sendSpeechText(conf),
                          decoration: InputDecoration(
                            hintText: 'Speak or send in ${conf.myLanguage.nativeName}...',
                            hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                            filled: true,
                            fillColor: Colors.white10,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF7F32FF)),
                        onPressed: conf.toggleLiveMicTranslation,
                        icon: Icon(
                          conf.isCapturingLiveSpeech ? Icons.stop_rounded : Icons.translate_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: AppTheme.onlineGreen),
                        onPressed: () => _sendSpeechText(conf),
                        icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                      ),
                    ],
                  ),
                ),

                // Bottom Control Toolbar
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.cosmicCardBg,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppTheme.cosmicCardBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Expanded(
                        child: _buildControlBtn(
                          icon: conf.isSpeakerOn ? Icons.volume_up : Icons.volume_off,
                          label: 'Speaker',
                          isActive: conf.isSpeakerOn,
                          onTap: conf.toggleSpeaker,
                        ),
                      ),
                      Expanded(
                        child: _buildControlBtn(
                          icon: conf.isCameraOn ? Icons.videocam : Icons.videocam_off,
                          label: 'Camera',
                          isActive: conf.isCameraOn,
                          onTap: conf.toggleCamera,
                        ),
                      ),
                      Expanded(
                        child: _buildControlBtn(
                          icon: conf.isMuted ? Icons.mic_off : Icons.mic,
                          label: 'Mic',
                          isActive: !conf.isMuted,
                          onTap: conf.toggleMute,
                        ),
                      ),
                      Expanded(
                        child: _buildControlBtn(
                          icon: Icons.person_add_alt_1_rounded,
                          label: 'Add',
                          isActive: true,
                          onTap: () => showAddParticipantsSheet(context, conf),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.liveRed,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.call_end, color: Colors.white, size: 17),
                              SizedBox(width: 4),
                              Text('Leave', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: _buildControlBtn(
                          icon: Icons.screen_share_outlined,
                          label: conf.isScreenSharing ? 'Sharing' : 'Screen',
                          isActive: conf.isScreenSharing,
                          onTap: conf.toggleScreenShare,
                        ),
                      ),
                      Expanded(
                        child: _buildControlBtn(
                          icon: Icons.shield_outlined,
                          label: 'Host',
                          isActive: true,
                          onTap: () => _openHostControlsModal(conf),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFullScreenParticipantView(
    GroupConferenceService conf,
    List<ConferenceParticipant> participants,
  ) {
    final target = participants.firstWhere(
      (p) => p.userId == _fullScreenUserId,
      orElse: () => participants.first,
    );
    final renderer = conf.rendererFor(target.userId);
    final hasLiveVideo = renderer != null &&
        renderer.srcObject != null &&
        target.isCameraOn &&
        (renderer.srcObject?.getVideoTracks().isNotEmpty ?? false);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasLiveVideo)
          Positioned.fill(
            child: RTCVideoView(
              renderer,
              mirror: target.isSelf,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            ),
          )
        else
          Container(
            color: AppTheme.cosmicBackground,
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: target.isSelf ? Colors.indigo : Colors.teal,
                  child: Text(
                    target.displayName.isNotEmpty ? target.displayName[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  target.isSelf ? '${target.displayName} (You)' : target.displayName,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        Positioned(
          top: 12,
          right: 12,
          child: SafeArea(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black54,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () => setState(() => _fullScreenUserId = null),
              icon: const Icon(Icons.fullscreen_exit_rounded, size: 18),
              label: const Text('Grid', style: TextStyle(fontSize: 12)),
            ),
          ),
        ),
        if (conf.captions.isNotEmpty)
          Positioned(
            left: 16,
            right: 16,
            bottom: 84,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.68),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24),
              ),
              child: Text(
                '${conf.captions.first.senderName}: ${conf.captions.first.translatedText}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: SafeArea(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildControlBtn(
                  icon: conf.isMuted ? Icons.mic_off : Icons.mic,
                  label: conf.isMuted ? 'Unmute' : 'Mic',
                  isActive: !conf.isMuted,
                  onTap: conf.toggleMute,
                ),
                _buildControlBtn(
                  icon: conf.isCameraOn ? Icons.videocam : Icons.videocam_off,
                  label: 'Cam',
                  isActive: conf.isCameraOn,
                  onTap: conf.toggleCamera,
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.redAccent,
                    child: Icon(Icons.call_end, color: Colors.white, size: 22),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVideoTile(GroupConferenceService conf, ConferenceParticipant item) {
    final color = item.isSelf ? Colors.indigo : Colors.teal;
    final lang = item.language;
    final renderer = conf.rendererFor(item.userId);
    final hasLiveVideo = renderer != null &&
        renderer.srcObject != null &&
        item.isCameraOn &&
        (renderer.srcObject?.getVideoTracks().isNotEmpty ?? false);

    return GestureDetector(
      onTap: () => setState(() => _fullScreenUserId = item.userId),
      child: Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isSpeaking ? AppTheme.onlineGreen : AppTheme.cosmicCardBorder,
          width: item.isSpeaking ? 2 : 1,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (hasLiveVideo)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: RTCVideoView(
                  renderer,
                  mirror: item.isSelf,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              ),
            )
          else ...[
            if (!item.isSelf && renderer != null && renderer.srcObject != null)
              SizedBox(
                width: 1,
                height: 1,
                child: RTCVideoView(renderer),
              ),
            CircleAvatar(
              radius: 26,
              backgroundColor: color,
              child: Text(
                item.displayName.isNotEmpty ? item.displayName[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.fullscreen_rounded, color: Colors.white70, size: 14),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
              child: Text('${lang.flagEmoji} ${lang.code.split('-').first.toUpperCase()}',
                  style: const TextStyle(color: Colors.white, fontSize: 10)),
            ),
          ),
          Positioned(
            bottom: 8,
            left: 8,
            right: 8,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.isSelf ? '${item.displayName} (You)' : item.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                Icon(
                  item.isMuted ? Icons.mic_off : Icons.mic,
                  color: item.isMuted ? Colors.redAccent : AppTheme.onlineGreen,
                  size: 14,
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildControlBtn({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: isActive ? Colors.white : Colors.white38, size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: isActive ? Colors.white70 : Colors.white38, fontSize: 10),
          ),
        ],
      ),
    );
  }

  void _openHostControlsModal(GroupConferenceService conf) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1B4B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Icon(Icons.shield, color: AppTheme.onlineGreen, size: 20),
                SizedBox(width: 8),
                Text('Video Meeting Host Controls', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: widget.roomId ?? conf.roomGuid));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Room share code copied')),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.vpn_key_rounded, color: Colors.amberAccent, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Room Name / Share ID', style: TextStyle(color: Colors.white54, fontSize: 11)),
                          Text(
                            widget.roomName,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.copy_rounded, color: Colors.white70, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_add_alt_1_rounded, color: AppTheme.cosmicAccentCyan),
              title: const Text('Add People to Call', style: TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                Navigator.pop(ctx);
                showAddParticipantsSheet(context, conf);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.mic_off_rounded, color: Colors.redAccent),
              title: const Text('Mute All Participants', style: TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                Navigator.pop(ctx);
                conf.muteAllParticipants();
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline_rounded, color: Color(0xFF818CF8)),
              title: const Text('Lock Meeting Room', style: TextStyle(color: Colors.white, fontSize: 14)),
              trailing: Switch(
                value: conf.isRoomLocked,
                onChanged: (_) {
                  conf.toggleRoomLock();
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
