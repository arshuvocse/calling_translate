import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'services/platform_audio_bridge.dart';

class IncomingRingtone {
  static const _channel = MethodChannel('voice_translator_app/ringtone');
  static bool _isRinging = false;

  static Future<void> start() async {
    if (_isRinging) return;
    _isRinging = true;

    if (kIsWeb) {
      PlatformAudioBridge.startWebIncomingRingtone();
      return;
    }

    try {
      await _channel.invokeMethod<void>('start');
    } on MissingPluginException {
      // Headless unit test / unsupported host platform.
    } on PlatformException {
      // Ringtone availability depends on device settings; call flow should continue.
    }
  }

  static Future<void> stop() async {
    _isRinging = false;

    if (kIsWeb) {
      PlatformAudioBridge.stopWebTones();
      return;
    }

    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // Headless unit test / unsupported host platform.
    } on PlatformException {
      // Ignore stop failures when closing call dialog.
    }
  }
}
