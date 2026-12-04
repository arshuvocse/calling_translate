import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:flutter/foundation.dart';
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

@JS('window.SkayHighAudio')
external JSObject? get _skayHighAudio;

class PlatformAudioBridge {
  PlatformAudioBridge._();

  static bool _asBool(JSAny? value) =>
      value != null && value.isA<JSBoolean>() && (value as JSBoolean).toDart;

  static String _propString(JSObject obj, String key, [String fallback = '']) {
    final val = obj.getProperty(key.toJS);
    if (val != null && val.isA<JSString>()) {
      return (val as JSString).toDart;
    }
    return fallback;
  }

  static int _propInt(JSObject obj, String key, [int fallback = 0]) {
    final val = obj.getProperty(key.toJS);
    if (val != null && val.isA<JSNumber>()) {
      return (val as JSNumber).toDartInt;
    }
    return fallback;
  }

  static JSObject? _presetToJs(VoiceChangerPreset preset) {
    final obj = JSObject();
    obj.setProperty('id'.toJS, preset.id.toJS);
    obj.setProperty('pitchSemitones'.toJS, preset.pitchSemitones.toJS);
    obj.setProperty('playbackRate'.toJS, preset.playbackRate.toJS);
    obj.setProperty('warmthDrive'.toJS, preset.warmthDrive.toJS);
    obj.setProperty('roboticRingHz'.toJS, preset.roboticRingHz.toJS);
    obj.setProperty('echoMix'.toJS, preset.echoMix.toJS);
    obj.setProperty('echoDelayMs'.toJS, preset.echoDelayMs.toJS);
    return obj;
  }

  static bool attachWebVoiceChanger(
    Object? localMediaStream, [
    void Function(String base64Pcm16)? onPcm16Base64,
  ]) {
    final bridge = _skayHighAudio;
    if (bridge == null || localMediaStream == null) return false;
    try {
      final jsStream = (localMediaStream as dynamic).jsStream as JSAny?;
      if (jsStream == null) return false;
      final cb = onPcm16Base64 != null
          ? ((JSString base64) {
              onPcm16Base64(base64.toDart);
            }).toJS
          : null;
      final res = bridge.callMethod('attachVoiceChanger'.toJS, jsStream, cb);
      return _asBool(res);
    } catch (e) {
      debugPrint('Web voice changer attach skipped: $e');
      return false;
    }
  }

  static void setVoicePreset(VoiceChangerPreset preset) {
    final bridge = _skayHighAudio;
    if (bridge == null) return;
    try {
      final jsPreset = _presetToJs(preset);
      if (jsPreset != null) {
        bridge.callMethod('setVoicePreset'.toJS, jsPreset);
      }
    } catch (_) {}
  }

  static void resumeWebAudio() {
    try {
      _skayHighAudio?.callMethod('resumeAudioContext'.toJS);
      _skayHighAudio?.callMethod('ensureRemoteAudioPlaying'.toJS);
    } catch (_) {}
  }

  static void ensureWebRemoteAudioPlaying() {
    try {
      _skayHighAudio?.callMethod('ensureRemoteAudioPlaying'.toJS);
    } catch (_) {}
  }

  static void setWebRemoteAudioMuted(bool muted) {
    try {
      _skayHighAudio?.callMethod('setRemoteAudioMuted'.toJS, muted.toJS);
    } catch (_) {}
  }

  static bool isWebAudioPlaybackBlocked() {
    try {
      final res = _skayHighAudio?.callMethod('isAudioPlaybackBlocked'.toJS);
      return _asBool(res);
    } catch (_) {
      return false;
    }
  }

  static void detachWebVoiceChanger() {
    try {
      _skayHighAudio?.callMethod('detachVoiceChanger'.toJS);
    } catch (_) {}
  }

  static bool playBase64WithEffect(
    String base64Audio,
    VoiceChangerPreset preset,
    VoidCallback onComplete,
  ) {
    final bridge = _skayHighAudio;
    if (bridge == null || base64Audio.isEmpty) return false;
    try {
      final jsPreset = _presetToJs(preset);
      final doneCb = (() {
        onComplete();
      }).toJS;
      final res = bridge.callMethod(
        'playAudioBase64WithEffect'.toJS,
        base64Audio.toJS,
        jsPreset,
        doneCb,
      );
      return _asBool(res);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> speakText(
    String text, {
    required String langCode,
    double pitch = 1.0,
    double rate = 1.0,
  }) async {
    final bridge = _skayHighAudio;
    if (bridge == null || text.trim().isEmpty) return false;
    try {
      final res = bridge.callMethod(
        'speakText'.toJS,
        text.toJS,
        langCode.toJS,
        pitch.toJS,
        rate.toJS,
      );
      return _asBool(res);
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopSpeaking() async {
    final bridge = _skayHighAudio;
    if (bridge == null) return;
    try {
      if (bridge.has('stopSpeaking')) {
        bridge.callMethod('stopSpeaking'.toJS);
      }
    } catch (_) {}
  }

  static bool startWebIncomingRingtone() {
    final bridge = _skayHighAudio;
    if (bridge == null) return false;
    try {
      bridge.callMethod('startIncomingRingtone'.toJS);
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool startWebOutgoingRingback() {
    final bridge = _skayHighAudio;
    if (bridge == null) return false;
    try {
      bridge.callMethod('startOutgoingRingback'.toJS);
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool playWebConnectedChime() {
    final bridge = _skayHighAudio;
    if (bridge == null) return false;
    try {
      bridge.callMethod('playConnectedChime'.toJS);
      return true;
    } catch (_) {
      return false;
    }
  }

  static void stopWebTones() {
    try {
      _skayHighAudio?.callMethod('stopAllTones'.toJS);
    } catch (_) {}
  }

  static Future<PickedMediaFile?> pickMediaFile({String accept = 'image/*,video/*'}) async {
    final bridge = _skayHighAudio;
    if (bridge == null) return null;
    final completer = Completer<PickedMediaFile?>();
    try {
      final cb = ((JSObject? fileObj) {
        if (fileObj == null) {
          if (!completer.isCompleted) completer.complete(null);
          return;
        }
        try {
          final name = _propString(fileObj, 'name', 'media');
          final type = _propString(fileObj, 'type');
          final size = _propInt(fileObj, 'size');
          final dataUrl = _propString(fileObj, 'dataUrl');
          if (!completer.isCompleted) {
            completer.complete(dataUrl.isEmpty
                ? null
                : PickedMediaFile(name: name, mimeType: type, size: size, dataUrl: dataUrl));
          }
        } catch (_) {
          if (!completer.isCompleted) completer.complete(null);
        }
      }).toJS;
      bridge.callMethod('pickMediaFile'.toJS, accept.toJS, cb);
    } catch (_) {
      if (!completer.isCompleted) completer.complete(null);
    }
    return completer.future.timeout(const Duration(minutes: 2), onTimeout: () => null);
  }

  static Future<PickedMediaFile?> pickAndUploadMediaFile({
    required String uploadUrl,
    required String token,
    String accept = 'image/*,video/*',
  }) async {
    final bridge = _skayHighAudio;
    if (bridge == null) return null;
    final completer = Completer<PickedMediaFile?>();
    try {
      final cb = ((JSObject? fileObj) {
        if (fileObj == null) {
          if (!completer.isCompleted) completer.complete(null);
          return;
        }
        try {
          final name = _propString(fileObj, 'name', 'media');
          final type = _propString(fileObj, 'type');
          final size = _propInt(fileObj, 'size');
          final dataUrl = _propString(fileObj, 'dataUrl');
          if (!completer.isCompleted) {
            completer.complete(dataUrl.isEmpty
                ? null
                : PickedMediaFile(name: name, mimeType: type, size: size, dataUrl: dataUrl));
          }
        } catch (_) {
          if (!completer.isCompleted) completer.complete(null);
        }
      }).toJS;
      bridge.callMethod(
        'pickAndUploadMediaFile'.toJS,
        accept.toJS,
        uploadUrl.toJS,
        token.toJS,
        cb,
      );
    } catch (_) {
      if (!completer.isCompleted) completer.complete(null);
    }
    return completer.future.timeout(const Duration(minutes: 5), onTimeout: () => null);
  }

  static bool initWebMeshChannel(void Function(String jsonPayload) onMessage) {
    final bridge = _skayHighAudio;
    if (bridge == null) return false;
    try {
      final cb = ((JSString msg) {
        onMessage(msg.toDart);
      }).toJS;
      final res = bridge.callMethod('initMeshChannel'.toJS, cb);
      return _asBool(res);
    } catch (_) {
      return false;
    }
  }

  static bool postWebMeshMessage(String jsonPayload) {
    final bridge = _skayHighAudio;
    if (bridge == null) return false;
    try {
      final res = bridge.callMethod('postMeshMessage'.toJS, jsonPayload.toJS);
      return _asBool(res);
    } catch (_) {
      return false;
    }
  }

  static bool startWebSpeechRecognition(
    String langCode, {
    required void Function(String transcript) onTranscript,
    void Function(String status)? onStatus,
  }) {
    final bridge = _skayHighAudio;
    if (bridge == null) return false;
    try {
      final txCb = ((JSString text) {
        onTranscript(text.toDart);
      }).toJS;
      final stCb = ((JSString st) {
        onStatus?.call(st.toDart);
      }).toJS;
      final res = bridge.callMethod(
        'startSpeechRecognition'.toJS,
        langCode.toJS,
        txCb,
        stCb,
      );
      return _asBool(res);
    } catch (_) {
      return false;
    }
  }

  static void stopWebSpeechRecognition() {
    try {
      _skayHighAudio?.callMethod('stopSpeechRecognition'.toJS);
    } catch (_) {}
  }

  static bool toggleWebFullscreen() {
    final bridge = _skayHighAudio;
    if (bridge == null) return false;
    try {
      final res = bridge.callMethod('toggleFullscreen'.toJS);
      return _asBool(res);
    } catch (_) {
      return false;
    }
  }
}
