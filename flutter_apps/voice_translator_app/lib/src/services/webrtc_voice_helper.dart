import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'platform_audio_bridge.dart';
import 'realtime_voice_changer_service.dart';

/// Shared helper to route local WebRTC microphone streams through the real-time
/// voice changer DSP and push track updates to active peer senders.
class WebRtcVoiceHelper {
  WebRtcVoiceHelper._();

  static const Map<String, dynamic> standardIceConfig = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
      {
        'urls': 'turn:openrelay.metered.ca:80',
        'username': 'openrelay',
        'credential': 'openrelay',
      },
      {
        'urls': 'turn:openrelay.metered.ca:443',
        'username': 'openrelay',
        'credential': 'openrelay',
      },
      {
        'urls': 'turn:openrelay.metered.ca:443?transport=tcp',
        'username': 'openrelay',
        'credential': 'openrelay',
      },
    ],
    'sdpSemantics': 'unified-plan',
  };

  /// Attaches the Web Audio DSP voice changer to [localStream] (on Web)
  /// and applies [preset]. Returns true if Web DSP attached cleanly.
  static bool attachAndApplyPreset(
    MediaStream? localStream,
    VoiceChangerPreset preset, {
    void Function(String pcm16Base64)? onPcm16Base64,
  }) {
    PlatformAudioBridge.setVoicePreset(preset);
    if (!kIsWeb || localStream == null) return false;
    final attached = PlatformAudioBridge.attachWebVoiceChanger(
      localStream,
      onPcm16Base64 ?? (_) {},
    );
    PlatformAudioBridge.setVoicePreset(preset);
    return attached;
  }

  /// Syncs active audio RTP senders on [peers] to transmit the processed track
  /// from [localStream], while enforcing mute and native dry-mic rules.
  static Future<void> syncPeersAudioTracks(
    Iterable<RTCPeerConnection?> peers,
    MediaStream? localStream, {
    required VoiceChangerPreset preset,
    required bool isMuted,
  }) async {
    PlatformAudioBridge.setVoicePreset(preset);
    if (localStream == null) return;

    final audioTracks = localStream.getAudioTracks();
    for (final track in audioTracks) {
      // On Web, localStream already holds the DSP-processed audio track.
      // On Native, mute dry hardware mic when a non-identity voice preset is active.
      final allowTrack = kIsWeb || preset.isIdentity;
      track.enabled = allowTrack ? !isMuted : false;
    }

    if (audioTracks.isEmpty) return;
    final activeAudioTrack = audioTracks.first;

    for (final peer in peers) {
      if (peer == null) continue;
      try {
        final senders = await peer.getSenders();
        for (final sender in senders) {
          if (sender.track?.kind == 'audio') {
            await sender.replaceTrack(activeAudioTrack);
          }
        }
      } catch (e) {
        debugPrint('syncPeersAudioTracks notice: $e');
      }
    }
  }
}

