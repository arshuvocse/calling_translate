import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/platform_audio_bridge.dart';
import '../services/realtime_voice_changer_service.dart';

/// Compact glass pill showing the active Real-Time Voice Effect.
class VoiceChangerBadgePill extends StatelessWidget {
  final VoiceChangerPreset preset;
  final VoidCallback onTap;
  final bool compact;

  const VoiceChangerBadgePill({
    super.key,
    required this.preset,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isModified = !preset.isIdentity;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 5 : 7,
          ),
          decoration: BoxDecoration(
            color: isModified
                ? preset.accentColor.withValues(alpha: 0.22)
                : const Color(0xFF1E293B).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isModified ? preset.accentColor : Colors.white24,
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                preset.icon,
                color: isModified ? preset.accentColor : Colors.white70,
                size: compact ? 14 : 16,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  compact ? preset.name : 'Voice: ${preset.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.tune_rounded,
                color: Colors.white60,
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive bottom sheet to switch real-time voice pitch/timbre presets
/// and preview an audible synthesized sample processed by the DSP engine.
Future<VoiceChangerPreset?> showVoiceChangerModal(
  BuildContext context, {
  required VoiceChangerPreset currentPreset,
  Future<void> Function(VoiceChangerPreset preset)? onPreviewAudio,
}) async {
  VoiceChangerPreset selected = currentPreset;
  AudioPlayer? previewPlayer;
  bool isPlayingPreview = false;

  Future<void> playPreview(
    VoiceChangerPreset preset,
    void Function(void Function()) setModalState,
  ) async {
    setModalState(() => isPlayingPreview = true);
    try {
      if (onPreviewAudio != null) {
        await onPreviewAudio(preset);
      } else {
        final wavBytes = RealtimeVoiceChangerService.generateSampleVoiceWave(
          durationMs: 750,
          preset: preset,
        );
        if (!kIsWeb ||
            !PlatformAudioBridge.playBase64WithEffect(
              base64Encode(wavBytes),
              preset,
              () {},
            )) {
          previewPlayer ??= AudioPlayer();
          await previewPlayer!.setPlaybackRate(preset.playbackRate.clamp(0.5, 2.0));
          await previewPlayer!.play(BytesSource(wavBytes));
        }
      }
    } catch (_) {
      // Headless / Web Audio autoplay guards should never crash UI
    } finally {
      await Future.delayed(const Duration(milliseconds: 800));
      if (context.mounted) {
        setModalState(() => isPlayingPreview = false);
      }
    }
  }

  final result = await showModalBottomSheet<VoiceChangerPreset>(
    context: context,
    backgroundColor: const Color(0xFF0F172A),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (modalCtx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.78,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: selected.accentColor.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.graphic_eq_rounded,
                          color: selected.accentColor,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Real-Time AI Voice Changer',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Live PCM16 pitch shift, warmth, synth & spatial FX',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white54),
                        onPressed: () => Navigator.pop(modalCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: RealtimeVoiceChangerService.presets.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final preset = RealtimeVoiceChangerService.presets[index];
                        final isSelected = preset.id == selected.id;
                        return InkWell(
                          onTap: () {
                            setModalState(() => selected = preset);
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? preset.accentColor.withValues(alpha: 0.16)
                                  : const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? preset.accentColor
                                    : const Color(0xFF334155),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: preset.accentColor
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    preset.icon,
                                    color: preset.accentColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              preset.name,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: preset.accentColor
                                                  .withValues(alpha: 0.2),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              preset.badge,
                                              style: TextStyle(
                                                color: preset.accentColor,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        preset.subtitle,
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked,
                                  color: isSelected
                                      ? preset.accentColor
                                      : Colors.white24,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: selected.accentColor),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            isPlayingPreview
                                ? Icons.graphic_eq_rounded
                                : Icons.volume_up_rounded,
                            color: selected.accentColor,
                            size: 18,
                          ),
                          label: Text(
                            isPlayingPreview ? 'Playing...' : 'Preview FX',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          onPressed: isPlayingPreview
                              ? null
                              : () => playPreview(selected, setModalState),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selected.accentColor,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          label: Text(
                            'Apply ${selected.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          onPressed: () => Navigator.pop(modalCtx, selected),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ),
          );
        },
      );
    },
  );

  await previewPlayer?.dispose();
  return result;
}

