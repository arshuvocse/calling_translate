import 'dart:async';
import 'package:flutter/services.dart';
import 'realtime_voice_changer_service.dart';

class PickedMediaFile {
  final String name;
  final String mimeType;
  final int size;
  final String dataUrl;

  const PickedMediaFile({
    required this.name,
    required this.mimeType,
    required this.size,
    required this.dataUrl,
  });
}

class PlatformAudioBridge {
  PlatformAudioBridge._();

  static const _callAudioChannel = MethodChannel('voice_translator_app/call_audio');

  static bool attachWebVoiceChanger(
    Object? localMediaStream,
    void Function(String base64Pcm16) onPcm16Base64,
  ) =>
      false;

  static void setVoicePreset(VoiceChangerPreset preset) {}

  static void detachWebVoiceChanger() {}

  static bool playBase64WithEffect(
    String base64Audio,
    VoiceChangerPreset preset,
    VoidCallback onComplete,
  ) =>
      false;

  static Future<bool> speakText(
    String text, {
    required String langCode,
    double pitch = 1.0,
    double rate = 1.0,
  }) async {
    try {
      await _callAudioChannel.invokeMethod('speakText', {
        'text': text,
        'lang': langCode,
        'pitch': pitch,
        'rate': rate,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopSpeaking() async {
    try {
      await _callAudioChannel.invokeMethod('stopSpeaking');
    } catch (_) {}
  }

  static bool startWebIncomingRingtone() => false;
  static bool startWebOutgoingRingback() => false;
  static bool playWebConnectedChime() => false;
  static void stopWebTones() {}

  static Future<PickedMediaFile?> pickMediaFile({String accept = 'image/*,video/*'}) async => null;

  static bool initWebMeshChannel(void Function(String jsonPayload) onMessage) => false;
  static bool postWebMeshMessage(String jsonPayload) => false;

  static bool startWebSpeechRecognition(
    String langCode, {
    required void Function(String transcript) onTranscript,
    void Function(String status)? onStatus,
  }) =>
      false;

  static void stopWebSpeechRecognition() {}

  static bool toggleWebFullscreen() => false;
}
