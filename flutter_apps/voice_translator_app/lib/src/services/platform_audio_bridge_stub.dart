import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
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
    Object? localMediaStream, [
    void Function(String base64Pcm16)? onPcm16Base64,
  ]) =>
      false;

  static void setVoicePreset(VoiceChangerPreset preset) {}

  static void resumeWebAudio() {}

  static void ensureWebRemoteAudioPlaying() {}

  static void setWebRemoteAudioMuted(bool muted) {}

  static bool isWebAudioPlaybackBlocked() => false;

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

  static Future<PickedMediaFile?> pickMediaFile({String accept = 'image/*,video/*'}) async {
    try {
      final picker = ImagePicker();
      XFile? file;
      final wantsVideo = accept.contains('video');
      final wantsImage = accept.contains('image');
      if (wantsVideo && !wantsImage) {
        file = await picker.pickVideo(source: ImageSource.gallery);
      } else if (wantsImage && !wantsVideo) {
        file = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
          maxWidth: 1920,
        );
      } else {
        file = await picker.pickMedia();
      }
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      final isVid = wantsVideo && !wantsImage ||
          file.name.toLowerCase().endsWith('.mp4') ||
          file.name.toLowerCase().endsWith('.mov') ||
          file.name.toLowerCase().endsWith('.webm');
      final mime = isVid ? 'video/mp4' : 'image/jpeg';
      final dataUrl = !isVid && bytes.length <= 1536 * 1024
          ? 'data:$mime;base64,${base64Encode(bytes)}'
          : '';
      return PickedMediaFile(
        name: file.name,
        mimeType: mime,
        size: bytes.length,
        dataUrl: dataUrl,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<PickedMediaFile?> pickAndUploadMediaFile({
    required String uploadUrl,
    required String token,
    String accept = 'image/*,video/*',
  }) async {
    try {
      final picker = ImagePicker();
      XFile? file;
      final wantsVideo = accept.contains('video');
      final wantsImage = accept.contains('image');
      if (wantsVideo && !wantsImage) {
        file = await picker.pickVideo(source: ImageSource.gallery);
      } else if (wantsImage && !wantsVideo) {
        file = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
          maxWidth: 1920,
        );
      } else {
        file = await picker.pickMedia();
      }
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      final req = http.MultipartRequest('POST', Uri.parse(uploadUrl));
      if (token.isNotEmpty) {
        req.headers['Authorization'] = 'Bearer $token';
      }
      req.files.add(http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: file.name,
      ));
      final streamed = await req.send();
      final body = await streamed.stream.bytesToString();
      if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        final url = decoded['url']?.toString() ?? '';
        if (url.isNotEmpty) {
          return PickedMediaFile(
            name: file.name,
            mimeType: decoded['mimeType']?.toString() ?? '',
            size: bytes.length,
            dataUrl: url,
          );
        }
      }
    } catch (_) {}
    return null;
  }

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
