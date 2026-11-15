import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'services/platform_audio_bridge.dart';

class CallAudioFeedback {
  static const _channel = MethodChannel('voice_translator_app/call_audio');
  Timer? _ringTimer;
  bool _ringing = false;

  Future<void> startRingingBeeps() async {
    if (_ringing) return;
    _ringing = true;

    if (kIsWeb) {
      PlatformAudioBridge.startWebOutgoingRingback();
      return;
    }

    await _invoke('ringingBeep');
    _ringTimer?.cancel();
    _ringTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _invoke('ringingBeep'),
    );
  }

  void stopRingingBeeps() {
    _ringing = false;
    _ringTimer?.cancel();
    _ringTimer = null;

    if (kIsWeb) {
      PlatformAudioBridge.stopWebTones();
      return;
    }

    unawaited(_invoke('stopTone'));
  }

  Future<void> playConnected() async {
    stopRingingBeeps();

    if (kIsWeb) {
      PlatformAudioBridge.playWebConnectedChime();
      return;
    }

    await _invoke('connected');
  }

  Future<void> _invoke(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on MissingPluginException {
      // Ignore in widget tests / unsupported host targets.
    } on PlatformException {
      // Audio feedback is best-effort and should never fail call setup.
    }
  }

  void dispose() {
    stopRingingBeeps();
  }
}
