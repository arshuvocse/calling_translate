import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Canonical voice changer & AI timbre preset shared across
/// Audio Calls, Video Calls, Live Broadcasts, Live Interpreter, and Voice Notes.
class VoiceChangerPreset {
  final String id;
  final String name;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color accentColor;
  final double pitchSemitones;
  final double playbackRate;
  final double warmthDrive;
  final double roboticRingHz;
  final double echoMix;
  final int echoDelayMs;

  const VoiceChangerPreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.accentColor,
    this.pitchSemitones = 0.0,
    this.playbackRate = 1.0,
    this.warmthDrive = 0.0,
    this.roboticRingHz = 0.0,
    this.echoMix = 0.0,
    this.echoDelayMs = 80,
  });

  bool get isIdentity =>
      pitchSemitones == 0.0 &&
      (playbackRate - 1.0).abs() < 0.001 &&
      warmthDrive == 0.0 &&
      roboticRingHz == 0.0 &&
      echoMix == 0.0;
}

class RealtimeVoiceChangerService {
  static const List<VoiceChangerPreset> presets = [
    VoiceChangerPreset(
      id: 'natural',
      name: 'Original AI Voice',
      subtitle: 'Preserves your natural vocal tone & pitch',
      badge: 'Natural',
      icon: Icons.record_voice_over_rounded,
      accentColor: Color(0xFF06B6D4),
      pitchSemitones: 0.0,
      playbackRate: 1.0,
    ),
    VoiceChangerPreset(
      id: 'deep_studio',
      name: 'Deep Studio',
      subtitle: 'Rich warm bass baritone (-4.5 st)',
      badge: 'Bass',
      icon: Icons.mic_external_on_rounded,
      accentColor: Color(0xFF3B82F6),
      pitchSemitones: -4.5,
      playbackRate: 0.94,
      warmthDrive: 0.45,
    ),
    VoiceChangerPreset(
      id: 'warm_clear',
      name: 'Melodic Sweet',
      subtitle: 'Clear elevated vocal warmth (+2.5 st)',
      badge: 'Warm',
      icon: Icons.music_note_rounded,
      accentColor: Color(0xFFEC4899),
      pitchSemitones: 2.5,
      playbackRate: 1.03,
      warmthDrive: 0.2,
    ),
    VoiceChangerPreset(
      id: 'bright_high',
      name: 'Bright High',
      subtitle: 'Energetic high pitch effect (+6.0 st)',
      badge: 'High',
      icon: Icons.graphic_eq_rounded,
      accentColor: Color(0xFFF59E0B),
      pitchSemitones: 6.0,
      playbackRate: 1.12,
    ),
    VoiceChangerPreset(
      id: 'robotic_ai',
      name: 'Cyber Robotic',
      subtitle: 'Futuristic modulated synth voice',
      badge: 'Synth',
      icon: Icons.smart_toy_rounded,
      accentColor: Color(0xFF8B5CF6),
      pitchSemitones: -2.0,
      playbackRate: 0.98,
      warmthDrive: 0.3,
      roboticRingHz: 52.0,
    ),
    VoiceChangerPreset(
      id: 'broadcast_pro',
      name: 'Broadcast Pro',
      subtitle: 'Crisp FM studio presence & punch',
      badge: 'Live',
      icon: Icons.podcasts_rounded,
      accentColor: Color(0xFF10B981),
      pitchSemitones: -1.0,
      playbackRate: 1.0,
      warmthDrive: 0.55,
      echoMix: 0.14,
      echoDelayMs: 32,
    ),
    VoiceChangerPreset(
      id: 'galaxy_echo',
      name: 'Galaxy Echo',
      subtitle: 'Spatial concert hall depth & reverb',
      badge: 'Space',
      icon: Icons.spatial_audio_off_rounded,
      accentColor: Color(0xFF6366F1),
      pitchSemitones: -1.5,
      playbackRate: 0.96,
      echoMix: 0.38,
      echoDelayMs: 95,
    ),
  ];

  static VoiceChangerPreset byId(String? id) {
    if (id == null || id.isEmpty) return presets.first;
    return presets.firstWhere(
      (p) => p.id == id || p.name.toLowerCase() == id.toLowerCase(),
      orElse: () => presets.first,
    );
  }

  /// Transforms signed 16-bit little-endian PCM mono audio in real time
  /// while preserving output chunk duration.
  static Uint8List transformPcm16(
    Uint8List pcmBytes,
    VoiceChangerPreset preset, {
    int sampleRate = 16000,
  }) {
    final sampleCount = pcmBytes.length ~/ 2;
    if (sampleCount == 0 || preset.isIdentity) {
      return Uint8List.fromList(pcmBytes);
    }

    final inData = ByteData.sublistView(pcmBytes);
    final input = Float64List(sampleCount);
    for (int i = 0; i < sampleCount; i++) {
      input[i] = inData.getInt16(i * 2, Endian.little) / 32768.0;
    }

    // 1. Duration-preserving granular Hann-window overlap-add pitch shift.
    final Float64List pitched;
    if (preset.pitchSemitones.abs() > 0.05 && sampleCount >= 64) {
      final pitchFactor = math.pow(2.0, preset.pitchSemitones / 12.0).toDouble();
      pitched = _overlapAddPitchShift(input, pitchFactor);
    } else {
      pitched = Float64List.fromList(input);
    }

    // 2. Nonlinear warmth saturation + robotic ring modulation + comb echo.
    final delaySamples =
        math.max(1, (sampleRate * preset.echoDelayMs) ~/ 1000);
    final processed = Float64List(sampleCount);

    for (int i = 0; i < sampleCount; i++) {
      var sample = pitched[i];

      if (preset.warmthDrive > 0.0) {
        final drive = 1.0 + preset.warmthDrive * 1.8;
        sample = (sample * drive) / (1.0 + preset.warmthDrive * sample.abs());
      }

      if (preset.roboticRingHz > 0.0) {
        final carrier =
            math.sin(2.0 * math.pi * preset.roboticRingHz * i / sampleRate);
        sample = sample * (0.45 + 0.55 * carrier);
      }

      if (preset.echoMix > 0.0 && i >= delaySamples) {
        sample =
            (sample + preset.echoMix * processed[i - delaySamples]) /
            (1.0 + preset.echoMix * 0.45);
      }

      processed[i] = sample.clamp(-1.0, 1.0);
    }

    // 3. Re-encode as 16-bit little-endian PCM.
    final outBytes = Uint8List(sampleCount * 2);
    final outData = ByteData.sublistView(outBytes);
    for (int i = 0; i < sampleCount; i++) {
      final scaled = (processed[i] * 32767.0).round().clamp(-32768, 32767);
      outData.setInt16(i * 2, scaled, Endian.little);
    }
    return outBytes;
  }

  static Float64List _overlapAddPitchShift(
    Float64List input,
    double pitchFactor,
  ) {
    final n = input.length;
    final winSize = math.min(320, (n ~/ 2) * 2);
    if (winSize < 16) return Float64List.fromList(input);
    final hop = math.max(8, winSize ~/ 2);

    final out = Float64List(n);
    final norm = Float64List(n);

    final hann = Float64List(winSize);
    for (int k = 0; k < winSize; k++) {
      hann[k] = 0.5 * (1.0 - math.cos(2.0 * math.pi * k / (winSize - 1)));
    }

    for (int pos = 0; pos < n; pos += hop) {
      final center = pos + hop;
      for (int k = 0; k < winSize; k++) {
        final outIdx = pos + k;
        if (outIdx >= n) break;

        final readPos = center + (k - hop) * pitchFactor;
        final clampedPos = readPos.clamp(0.0, (n - 1).toDouble());
        final i0 = clampedPos.floor();
        final i1 = math.min(n - 1, i0 + 1);
        final frac = clampedPos - i0;
        final sample = input[i0] * (1.0 - frac) + input[i1] * frac;

        final w = hann[k];
        out[outIdx] += sample * w;
        norm[outIdx] += w;
      }
    }

    for (int i = 0; i < n; i++) {
      if (norm[i] > 1e-6) {
        out[i] /= norm[i];
      } else {
        out[i] = input[i];
      }
    }
    return out;
  }

  /// Transforms a WAV (RIFF PCM16) payload when a non-identity preset is active.
  /// Non-WAV payloads (e.g. MP3) are returned unchanged so compressed streams play cleanly.
  static Uint8List transformWavIfApplicable(
    Uint8List audioBytes,
    VoiceChangerPreset preset,
  ) {
    if (preset.isIdentity || audioBytes.length < 44) return audioBytes;

    // Check "RIFF" and "WAVE"
    if (audioBytes[0] != 0x52 ||
        audioBytes[1] != 0x49 ||
        audioBytes[2] != 0x46 ||
        audioBytes[3] != 0x46 ||
        audioBytes[8] != 0x57 ||
        audioBytes[9] != 0x41 ||
        audioBytes[10] != 0x56 ||
        audioBytes[11] != 0x45) {
      return audioBytes;
    }

    final headerView = ByteData.sublistView(audioBytes);
    final audioFormat = headerView.getUint16(20, Endian.little);
    final numChannels = headerView.getUint16(22, Endian.little);
    final sampleRate = headerView.getUint32(24, Endian.little);
    final bitsPerSample = headerView.getUint16(34, Endian.little);

    if (audioFormat != 1 || numChannels != 1 || bitsPerSample != 16) {
      return audioBytes;
    }

    // Locate the "data" subchunk safely.
    int offset = 12;
    while (offset + 8 <= audioBytes.length) {
      final chunkId = String.fromCharCodes(audioBytes.sublist(offset, offset + 4));
      final chunkSize = headerView.getUint32(offset + 4, Endian.little);
      final dataStart = offset + 8;
      if (chunkId == 'data') {
        final dataEnd = math.min(audioBytes.length, dataStart + chunkSize);
        final rawPcm = Uint8List.sublistView(audioBytes, dataStart, dataEnd);
        final transformedPcm =
            transformPcm16(rawPcm, preset, sampleRate: sampleRate);
        final result = Uint8List.fromList(audioBytes);
        result.setRange(dataStart, dataStart + transformedPcm.length, transformedPcm);
        return result;
      }
      offset = dataStart + chunkSize + (chunkSize.isOdd ? 1 : 0);
    }

    return audioBytes;
  }

  /// Generates a speech-like multi-formant PCM16 sample for real audible effect previews.
  static Uint8List generateSampleVoiceWave({
    int durationMs = 750,
    int sampleRate = 16000,
    VoiceChangerPreset? preset,
  }) {
    final totalSamples = (sampleRate * durationMs) ~/ 1000;
    final pcm = Uint8List(totalSamples * 2);
    final data = ByteData.sublistView(pcm);

    for (int i = 0; i < totalSamples; i++) {
      final t = i / sampleRate;
      // Expressive speech-like cadence across two syllables
      final syllableEnv =
          (math.sin(math.pi * (t / (durationMs / 1000.0))).abs()) *
          (0.65 + 0.35 * math.sin(2.0 * math.pi * 3.2 * t));
      final f0 = 155.0 + 30.0 * math.sin(2.0 * math.pi * 1.8 * t);
      final carrier =
          0.55 * math.sin(2.0 * math.pi * f0 * t) +
          0.28 * math.sin(2.0 * math.pi * (f0 * 2.0) * t) +
          0.14 * math.sin(2.0 * math.pi * (f0 * 3.0) * t);
      final sample = (carrier * syllableEnv * 0.55 * 32767.0)
          .round()
          .clamp(-32768, 32767);
      data.setInt16(i * 2, sample, Endian.little);
    }

    final processed = preset != null
        ? transformPcm16(pcm, preset, sampleRate: sampleRate)
        : pcm;
    return wrapPcm16AsWav(processed, sampleRate: sampleRate);
  }

  static Uint8List wrapPcm16AsWav(
    Uint8List pcmBytes, {
    int sampleRate = 16000,
    int numChannels = 1,
  }) {
    final byteRate = sampleRate * numChannels * 2;
    final blockAlign = numChannels * 2;
    final dataSize = pcmBytes.length;
    final wav = Uint8List(44 + dataSize);
    final b = ByteData.sublistView(wav);

    // RIFF header
    wav.setAll(0, [0x52, 0x49, 0x46, 0x46]); // RIFF
    b.setUint32(4, 36 + dataSize, Endian.little);
    wav.setAll(8, [0x57, 0x41, 0x56, 0x45]); // WAVE
    // fmt chunk
    wav.setAll(12, [0x66, 0x6D, 0x74, 0x20]); // "fmt "
    b.setUint32(16, 16, Endian.little); // PCM subchunk size
    b.setUint16(20, 1, Endian.little); // Linear PCM
    b.setUint16(22, numChannels, Endian.little);
    b.setUint32(24, sampleRate, Endian.little);
    b.setUint32(28, byteRate, Endian.little);
    b.setUint16(32, blockAlign, Endian.little);
    b.setUint16(34, 16, Endian.little);
    // data chunk
    wav.setAll(36, [0x64, 0x61, 0x74, 0x61]); // data
    b.setUint32(40, dataSize, Endian.little);
    wav.setRange(44, 44 + dataSize, pcmBytes);
    return wav;
  }
}

