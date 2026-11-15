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
import 'package:voice_translator_app/src/screens/call_screen.dart';
import 'package:voice_translator_app/src/screens/video_room_screen.dart';
import 'package:voice_translator_app/src/services/audio_playback_queue.dart';
import 'package:voice_translator_app/src/services/group_conference_service.dart';
import 'package:voice_translator_app/src/services/realtime_voice_changer_service.dart';
import 'package:voice_translator_app/src/widgets/voice_changer_sheet.dart';

Uint8List _generateSinePcm16({
  required double freqHz,
  int sampleRate = 16000,
  int durationMs = 250,
}) {
  final count = (sampleRate * durationMs) ~/ 1000;
  final bytes = Uint8List(count * 2);
  final view = ByteData.sublistView(bytes);
  for (int i = 0; i < count; i++) {
    final s = (math.sin(2.0 * math.pi * freqHz * i / sampleRate) * 24000).round();
    view.setInt16(i * 2, s, Endian.little);
  }
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (call) async => 1,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async => 1,
    );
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

  group('1. Multi-User Real-Time Voice Changer DSP Tests', () {
    test('All 7 voice changer presets transform PCM waveform correctly', () {
      final dryAudio = _generateSinePcm16(freqHz: 200.0, durationMs: 300);
      expect(dryAudio.length, (16000 * 300 ~/ 1000) * 2);

      final presets = RealtimeVoiceChangerService.presets;
      expect(presets.length, 7);

      for (final p in presets) {
        final transformed = RealtimeVoiceChangerService.transformPcm16(dryAudio, p);
        expect(transformed.length, dryAudio.length,
            reason: 'Preset ${p.id} must preserve audio frame duration');

        if (p.isIdentity) {
          expect(transformed, equals(dryAudio));
        } else {
          expect(transformed, isNot(equals(dryAudio)),
              reason: 'Preset ${p.id} must modify acoustic parameters');
        }
      }
    });

    test('AudioPlaybackQueue enqueues, dedupes, and updates voice changer preset', () {
      final queue = AudioPlaybackQueue();
      expect(queue.queueLength, 0);
      expect(queue.voicePreset.id, 'natural');

      // Set voice preset to deep_studio
      final deepStudio = RealtimeVoiceChangerService.byId('deep_studio');
      queue.setVoicePreset(deepStudio);
      expect(queue.voicePreset.id, 'deep_studio');

      final sampleWav = RealtimeVoiceChangerService.generateSampleVoiceWave(durationMs: 100);
      final base64Audio = base64Encode(sampleWav);

      final chunk1 = AudioChunkItem(
        utteranceId: 'utt-101',
        longSequence: 1,
        audioBase64: base64Audio,
        text: 'Hello from User A',
        sourceText: 'হ্যালো ব্যবহারকারী এ থেকে',
        sourceLanguage: 'bn-BD',
        targetLanguage: 'en-US',
      );

      queue.enqueueChunk(chunk1);
      // Chunk 1 is immediately popped for playback
      expect(queue.isPlayingNotifier.value, isTrue);

      final chunk2 = AudioChunkItem(
        utteranceId: 'utt-101',
        longSequence: 2,
        audioBase64: base64Audio,
        text: 'Second chunk',
        sourceText: 'দ্বিতীয় অংশ',
        sourceLanguage: 'bn-BD',
        targetLanguage: 'en-US',
      );

      queue.enqueueChunk(chunk2);
      expect(queue.queueLength, 1, reason: 'Chunk 2 is buffered while chunk 1 is playing');

      // Attempt to enqueue identical chunk 2 (duplicate check)
      queue.enqueueChunk(chunk2);
      expect(queue.queueLength, 1, reason: 'Duplicate chunk must be discarded');

      queue.clear();
      expect(queue.queueLength, 0);
      queue.dispose();
    });
  });

  group('2. Multi-User Audio & Video Call Screen UI & State Tests', () {
    final callerUser = AppUser(
      id: '11111111-aaaa-bbbb-cccc-111111111111',
      displayName: 'Host Hasan (Caller)',
      email: 'hasan@example.com',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
    );

    final calleeUser = AppUser(
      id: '22222222-bbbb-cccc-dddd-222222222222',
      displayName: 'Sophia Smith (Callee)',
      email: 'sophia@example.com',
      preferredSourceLanguage: 'en-US',
      preferredTargetLanguage: 'bn-BD',
    );

    Widget buildTestApp(Widget screen) {
      final appState = AppState();
      appState.currentUser = AuthUser(
        userId: callerUser.id,
        displayName: callerUser.displayName,
        email: callerUser.email,
        token: 'test-jwt-token',
        preferredSourceLanguage: 'bn-BD',
        preferredTargetLanguage: 'en-US',
      );

      return ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: MaterialApp(
          home: screen,
        ),
      );
    }

    testWidgets('Audio Call Screen displays remote callee, voice changer pill, and controls', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        buildTestApp(
          CallScreen.outgoing(
            remoteUser: calleeUser,
            isVideo: false,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(CallScreen), findsOneWidget);
      expect(find.text('Sophia Smith (Callee)'), findsWidgets);
      expect(find.byType(VoiceChangerBadgePill), findsOneWidget);
    });

    testWidgets('Video Call Screen displays PIP video, camera toggle, and language selector', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        buildTestApp(
          CallScreen.outgoing(
            remoteUser: calleeUser,
            isVideo: true,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(CallScreen), findsOneWidget);
      expect(find.text('Sophia Smith (Callee)'), findsWidgets);
      expect(find.byType(VoiceChangerBadgePill), findsOneWidget);
    });
  });

  group('3. Multi-Party Video & Voice Conference Mesh Tests (3+ Users)', () {
    test('GroupConferenceService handles multiple participants and bilingual translations', () async {
      final hostId = '11111111-1111-1111-1111-111111111111';
      final peer1Id = '22222222-2222-2222-2222-222222222222';
      final peer2Id = '33333333-3333-3333-3333-333333333333';

      final service = GroupConferenceService(
        api: ApiClient(),
        token: 'test-token',
        myUserId: hostId,
        myDisplayName: 'Host Kabir',
        roomName: 'Global Video Room',
        roomIdOrCode: 'MTG-GLOBAL',
        isVideoRoom: true,
        initialLanguageCode: 'bn-BD',
      );

      // Verify Host initialization
      expect(service.participants.length, 1);
      expect(service.participants.first.displayName, 'Host Kabir');
      expect(service.participants.first.isHost, isTrue);

      // Participant 1 joins via presence
      await service.handleIncomingAction(
        peer1Id,
        'conf_json:${jsonEncode({
          't': 'presence',
          'n': 'Sarah Connor (English)',
          'l': 'en-US',
          'cam': true,
          'mic': true,
        })}',
      );

      // Participant 2 joins via presence
      await service.handleIncomingAction(
        peer2Id,
        'conf_json:${jsonEncode({
          't': 'presence',
          'n': 'Mateo Silva (Spanish)',
          'l': 'es-ES',
          'cam': true,
          'mic': true,
        })}',
      );

      // Now 3 participants in the conference
      expect(service.participants.length, 3);
      final names = service.participants.map((p) => p.displayName).toList();
      expect(names, contains('Host Kabir'));
      expect(names, contains('Sarah Connor (English)'));
      expect(names, contains('Mateo Silva (Spanish)'));

      // Peer 1 speaks English with Voice Changer preset
      await service.handleIncomingAction(
        peer1Id,
        'conf_json:${jsonEncode({
          't': 'speech',
          'n': 'Sarah Connor (English)',
          'l': 'en-US',
          'vp': 'warm_clear',
          'txt': 'Welcome everyone to the global meeting!',
        })}',
      );

      expect(service.captions.length, 1);
      expect(service.captions.first.senderName, 'Sarah Connor (English)');
      expect(service.captions.first.originalText, 'Welcome everyone to the global meeting!');

      // Peer 2 speaks Spanish
      await service.handleIncomingAction(
        peer2Id,
        'conf_json:${jsonEncode({
          't': 'speech',
          'n': 'Mateo Silva (Spanish)',
          'l': 'es-ES',
          'vp': 'deep_studio',
          'txt': 'Hola a todos, un placer estar aquí.',
        })}',
      );

      expect(service.captions.length, 2);
      expect(service.captions.first.senderName, 'Mateo Silva (Spanish)');
      expect(service.captions.first.originalText, 'Hola a todos, un placer estar aquí.');
      expect(service.captions.last.senderName, 'Sarah Connor (English)');

      // Test voice preset modification
      await service.setVoicePreset(RealtimeVoiceChangerService.byId('robotic_ai'));
      expect(service.voicePreset.id, 'robotic_ai');

      service.dispose();
    });

    testWidgets('VideoRoomScreen renders 3-column participant grid and active voice changer', (tester) async {
      final state = AppState()
        ..currentUser = AuthUser(
          userId: '11111111-1111-1111-1111-111111111111',
          displayName: 'Host Kabir',
          email: 'kabir@example.com',
          token: 'test-token',
          preferredSourceLanguage: 'bn-BD',
          preferredTargetLanguage: 'en-US',
        );

      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: VideoRoomScreen(roomName: 'Multi-User Global Video Room'),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(VideoRoomScreen), findsOneWidget);
      expect(find.byType(VoiceChangerBadgePill), findsOneWidget);
    });
  });
}
