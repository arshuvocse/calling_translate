import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../services/group_conference_service.dart';
import '../services/language_config.dart';
import '../theme/app_theme.dart';
import '../widgets/voice_changer_sheet.dart';
import 'video_room_screen.dart';

class VoiceRoomScreen extends StatefulWidget {
  final String roomName;
  final String? roomId;

  const VoiceRoomScreen({
    super.key,
    this.roomName = 'Conference Room',
    this.roomId,
  });

  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen> {
  GroupConferenceService? _conference;
  final TextEditingController _speechInputController = TextEditingController();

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
        isVideoRoom: false,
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
    final selected = await showModalBottomSheet<SupportedLanguage>(
      context: context,
      backgroundColor: const Color(0xFF1E1B4B),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 14),
            const Text(
              'Select My Country Language',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Text(
                'You will hear and read every speaker in this conference in your chosen language.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: LanguageConfig.languages.length,
                itemBuilder: (_, idx) {
                  final lang = LanguageConfig.languages[idx];
                  final isCurrent = lang.code == conf.myLanguage.code;
                  return ListTile(
                    leading: Text(lang.flagEmoji, style: const TextStyle(fontSize: 24)),
                    title: Text(lang.displayName, style: const TextStyle(color: Colors.white, fontSize: 14)),
                    subtitle: Text(lang.nativeName, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    trailing: isCurrent
                        ? const Icon(Icons.check_circle_rounded, color: AppTheme.onlineGreen)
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

    if (selected != null && mounted) {
      await conf.setMyLanguage(selected);
    }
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
        final countries = conf.activeCountries;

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
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Global Multi-Country Voice Conference',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Voice Effects',
                onPressed: () async {
                  final chosen = await showVoiceChangerModal(
                    context,
                    currentPreset: conf.voicePreset,
                  );
                  if (chosen != null) {
                    conf.setVoicePreset(chosen);
                  }
                },
                icon: const Icon(Icons.auto_fix_high_rounded, color: Colors.amberAccent),
              ),
              IconButton(
                tooltip: 'Switch to Video Conference',
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => VideoRoomScreen(
                        roomName: widget.roomName,
                        roomId: widget.roomId ?? conf.roomGuid,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.videocam_rounded, color: Colors.white70),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Stats + My Country Language Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.cosmicCardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.cosmicCardBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              conf.formattedElapsed,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(width: 10),
                            const Icon(Icons.people_alt, color: AppTheme.onlineGreen, size: 15),
                            const SizedBox(width: 4),
                            Text(
                              '${participants.length} in room',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => _openLanguagePicker(conf),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7F32FF).withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFA855F7)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(conf.myLanguage.flagEmoji, style: const TextStyle(fontSize: 15)),
                              const SizedBox(width: 6),
                              Text(
                                'My Language: ${conf.myLanguage.nativeName}',
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white70, size: 16),
                            ],
                          ),
                        ),
                      ),
                      ActionChip(
                        avatar: Icon(
                          conf.autoSpeakTranslations ? Icons.record_voice_over : Icons.voice_over_off,
                          size: 15,
                          color: Colors.white,
                        ),
                        label: Text(
                          conf.autoSpeakTranslations ? 'Auto-Voice ON' : 'Auto-Voice OFF',
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                        ),
                        backgroundColor: conf.autoSpeakTranslations
                            ? AppTheme.onlineGreen.withValues(alpha: 0.3)
                            : Colors.white12,
                        side: BorderSide.none,
                        onPressed: conf.toggleAutoSpeakTranslations,
                      ),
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
                    ],
                  ),
                ),

                if (conf.remoteRenderers.isNotEmpty)
                  SizedBox(
                    width: 1,
                    height: 1,
                    child: Stack(
                      children: [
                        for (final renderer in conf.remoteRenderers)
                          Positioned.fill(
                            child: RTCVideoView(renderer),
                          ),
                      ],
                    ),
                  ),

                if (countries.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: countries.map((lang) {
                          return Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${lang.flagEmoji} ${lang.code.split('-').first.toUpperCase()}',
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                // Participant Grid
                SizedBox(
                  height: 116,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: participants.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (_, idx) => _buildSpeakerNode(participants[idx]),
                  ),
                ),

                // Live Translated Multi-Country Captions
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.cosmicCardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.cosmicCardBorder),
                    ),
                    child: conf.captions.isEmpty
                        ? Center(
                            child: Text(
                              'Tap Live Mic or type in ${conf.myLanguage.flagEmoji} ${conf.myLanguage.nativeName} below.\nEvery country participant hears and reads it in their own language.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white60, fontSize: 13, height: 1.45),
                            ),
                          )
                        : ListView.separated(
                            reverse: true,
                            itemCount: conf.captions.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final c = conf.captions[idx];
                              return Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: c.isSelf
                                      ? const Color(0xFF7F32FF).withValues(alpha: 0.22)
                                      : Colors.white.withValues(alpha: 0.07),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${c.sourceLangInfo.flagEmoji} ${c.senderName} → ${c.targetLangInfo.flagEmoji} ${c.targetLangInfo.nativeName}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      c.translatedText,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (c.originalText != c.translatedText) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        c.originalText,
                                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ),

                // Instant Multi-Country Speech Text Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _speechInputController,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          onSubmitted: (_) => _sendSpeechText(conf),
                          decoration: InputDecoration(
                            hintText: 'Speak or type in ${conf.myLanguage.nativeName}...',
                            hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                            filled: true,
                            fillColor: Colors.white10,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF7F32FF)),
                        onPressed: () => _sendSpeechText(conf),
                        icon: const Icon(Icons.send_rounded, color: Colors.white),
                      ),
                    ],
                  ),
                ),

                // Bottom Control Toolbar
                Container(
                  margin: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.cosmicCardBg,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppTheme.cosmicCardBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildControlBtn(
                        icon: conf.isSpeakerOn ? Icons.volume_up : Icons.volume_off,
                        label: 'Speaker',
                        isActive: conf.isSpeakerOn,
                        onTap: conf.toggleSpeaker,
                      ),
                      _buildControlBtn(
                        icon: conf.isMuted ? Icons.mic_off : Icons.mic,
                        label: conf.isMuted ? 'Muted' : 'Mic',
                        isActive: !conf.isMuted,
                        onTap: conf.toggleMute,
                      ),
                      GestureDetector(
                        onTap: conf.toggleLiveMicTranslation,
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: conf.isCapturingLiveSpeech ? Colors.redAccent : AppTheme.onlineGreen,
                            boxShadow: [
                              BoxShadow(
                                color: conf.isCapturingLiveSpeech ? Colors.redAccent : AppTheme.onlineGreen,
                                blurRadius: 16,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Icon(
                            conf.isCapturingLiveSpeech ? Icons.stop_rounded : Icons.translate_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                      _buildControlBtn(
                        icon: Icons.back_hand_outlined,
                        label: conf.isHandRaised ? 'Hand Up' : 'Raise Hand',
                        isActive: conf.isHandRaised,
                        onTap: conf.toggleHandRaise,
                      ),
                      _buildControlBtn(
                        icon: Icons.shield_outlined,
                        label: 'Host',
                        isActive: true,
                        onTap: () => _openHostControlsModal(conf),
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

  Widget _buildSpeakerNode(ConferenceParticipant speaker) {
    final color = speaker.isSelf ? const Color(0xFF7F32FF) : Colors.teal;
    final name = speaker.displayName;
    final lang = speaker.language;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            if (speaker.isSpeaking)
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.onlineGreen, width: 2.5),
                  boxShadow: [
                    BoxShadow(color: AppTheme.onlineGreen.withValues(alpha: 0.5), blurRadius: 12),
                  ],
                ),
              ),
            CircleAvatar(
              radius: 22,
              backgroundColor: color,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Text(lang.flagEmoji, style: const TextStyle(fontSize: 13)),
            ),
            if (speaker.isHandRaised)
              const Positioned(
                left: 0,
                top: 0,
                child: Icon(Icons.back_hand_rounded, color: Colors.amberAccent, size: 15),
              ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 72,
          child: Text(
            speaker.isSelf ? '$name (You)' : name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
          ),
        ),
        Text(
          lang.code,
          style: const TextStyle(color: AppTheme.onlineGreen, fontSize: 9, fontWeight: FontWeight.bold),
        ),
      ],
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
          Icon(icon, color: isActive ? Colors.white : Colors.white38, size: 22),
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
                Text('Meeting Room Host Controls', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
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
              leading: const Icon(Icons.mic_off_rounded, color: Colors.redAccent),
              title: const Text('Mute All Participants', style: TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                Navigator.pop(ctx);
                conf.muteAllParticipants();
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.back_hand_rounded, color: Colors.amberAccent),
              title: const Text('Lower All Hands', style: TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                Navigator.pop(ctx);
                conf.lowerAllHands();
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
