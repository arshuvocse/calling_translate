import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/api_client.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/video_room_screen.dart';
import 'package:voice_translator_app/src/screens/voice_room_screen.dart';
import 'package:voice_translator_app/src/services/group_conference_service.dart';
import 'package:voice_translator_app/src/services/realtime_voice_changer_service.dart';
import 'package:voice_translator_app/src/widgets/voice_changer_sheet.dart';

Uint8List _generateSinePcm16({
  required double freqHz,
  int sampleRate = 16000,
  int durationMs = 200,
}) {
  final n = (sampleRate * durationMs) ~/ 1000;
  final bytes = Uint8List(n * 2);
  final view = ByteData.sublistView(bytes);
  for (int i = 0; i < n; i++) {
    final s = (math.sin(2.0 * math.pi * freqHz * i / sampleRate) * 24000).round();
    view.setInt16(i * 2, s, Endian.little);
  }
  return bytes;
}

double _estimateZeroCrossingHz(Uint8List pcmBytes, {int sampleRate = 16000}) {
  final view = ByteData.sublistView(pcmBytes);
  final n = pcmBytes.length ~/ 2;
  int crossings = 0;
  int prev = view.getInt16(0, Endian.little);
  for (int i = 1; i < n; i++) {
    final cur = view.getInt16(i * 2, Endian.little);
    if ((prev < 0 && cur >= 0) || (prev > 0 && cur <= 0)) {
      crossings += 1;
    }
    prev = cur;
  }
  final durationSec = n / sampleRate;
  return (crossings / 2.0) / durationSec;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'),
      (call) async {
        if (call.method == 'hasPermission') return false;
        return null;
      },
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Real-time Voice Changer & Group Conference Mesh', () {
    test('transformPcm16 genuinely shifts frequency down (Deep Studio) and up (Bright High)', () {
      final dry = _generateSinePcm16(freqHz: 220.0);
      final natural = RealtimeVoiceChangerService.byId('natural');
      final deep = RealtimeVoiceChangerService.byId('deep_studio');
      final bright = RealtimeVoiceChangerService.byId('bright_high');

      final outNatural = RealtimeVoiceChangerService.transformPcm16(dry, natural);
      final outDeep = RealtimeVoiceChangerService.transformPcm16(dry, deep);
      final outBright = RealtimeVoiceChangerService.transformPcm16(dry, bright);

      final hzNatural = _estimateZeroCrossingHz(outNatural);
      final hzDeep = _estimateZeroCrossingHz(outDeep);
      final hzBright = _estimateZeroCrossingHz(outBright);

      expect(hzNatural, closeTo(220.0, 12.0));
      expect(hzDeep, lessThan(hzNatural * 0.85));
      expect(hzBright, greaterThan(hzNatural * 1.25));
    });

    test('GroupConferenceService propagates voice presets and ignores messages addressed to other peers', () async {
      final service = GroupConferenceService(
        api: ApiClient(),
        token: 'demo-token-qa',
        myUserId: '11111111-1111-1111-1111-111111111111',
        myDisplayName: 'Asad Host',
        roomName: 'Voice FX Room',
        roomIdOrCode: 'voice-fx-room-1',
        isVideoRoom: false,
        initialLanguageCode: 'bn-BD',
      );
      await service.connect();

      await service.setVoicePreset(RealtimeVoiceChangerService.byId('deep_studio'));
      expect(service.voicePreset.id, 'deep_studio');

      await service.handleIncomingAction(
        '22222222-2222-2222-2222-222222222222',
        'conf_json:${jsonEncode({
          't': 'rtc_offer',
          'to': '33333333-3333-3333-3333-333333333333',
          'sdp': 'fake-sdp',
          'sdpType': 'offer',
        })}',
      );

      await service.handleIncomingAction(
        '22222222-2222-2222-2222-222222222222',
        'conf_json:${jsonEncode({
          't': 'speech',
          'n': 'Guest Speaker',
          'l': 'bn-BD',
          'vp': 'bright_high',
          'txt': 'Assalamu Alaikum',
        })}',
      );

      expect(service.captions.length, 1);
      expect(service.captions.first.senderName, 'Guest Speaker');
      expect(service.captions.first.originalText, 'Assalamu Alaikum');
      service.dispose();
    });

    testWidgets('VoiceRoomScreen and VideoRoomScreen render active VoiceChangerBadgePill', (tester) async {
      final state = AppState()
        ..currentUser = AuthUser(
          userId: '11111111-1111-1111-1111-111111111111',
          displayName: 'QA User',
          email: 'qa@example.com',
          token: 'demo-token-qa',
          preferredSourceLanguage: 'bn-BD',
          preferredTargetLanguage: 'en-US',
        );

      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: VoiceRoomScreen(roomName: 'Voice Effect Stage'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(VoiceChangerBadgePill), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: VideoRoomScreen(roomName: 'Video Effect Stage'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(VoiceChangerBadgePill), findsOneWidget);
    });
  });
}

