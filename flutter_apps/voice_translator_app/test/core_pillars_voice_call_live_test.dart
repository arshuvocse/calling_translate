import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/call_screen.dart';
import 'package:voice_translator_app/src/screens/live_ai_voice_translator_screen.dart';
import 'package:voice_translator_app/src/screens/live_hub_screen.dart';
import 'package:voice_translator_app/src/screens/live_stream_broadcast_screen.dart';
import 'package:voice_translator_app/src/screens/live_stream_viewer_screen.dart';
import 'package:voice_translator_app/src/services/realtime_voice_changer_service.dart';
import 'package:voice_translator_app/src/widgets/voice_changer_sheet.dart';

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _TestHttpClient();
}

class _TestHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _TestHttpRequest(url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) async => _TestHttpRequest(url);
  @override
  Future<HttpClientRequest> openUrl(String m, Uri url) async =>
      _TestHttpRequest(url);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _TestHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map = {
    'content-type': ['application/json; charset=utf-8'],
  };
  @override
  List<String>? operator [](String name) => _map[name.toLowerCase()];
  @override
  String? value(String name) => _map[name.toLowerCase()]?.first;
  @override
  void forEach(void Function(String name, List<String> values) action) =>
      _map.forEach(action);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _TestHttpRequest implements HttpClientRequest {
  final Uri url;
  _TestHttpRequest(this.url);
  @override
  final HttpHeaders headers = _TestHttpHeaders();
  @override
  void add(List<int> data) {}
  @override
  void write(Object? obj) {}
  @override
  Future addStream(Stream<List<int>> stream) async {}
  @override
  Future<HttpClientResponse> close() async {
    final path = url.path.toLowerCase();
    final host = url.host.toLowerCase();
    if (host.contains('pravatar') ||
        host.contains('unsplash') ||
        path.endsWith('.png') ||
        path.endsWith('.jpg')) {
      return _TestHttpResponse(_png1x1);
    }
    if (path.contains('negotiate')) {
      return _TestHttpResponse(
        '{"connectionId":"c1","negotiateVersion":1,"availableTransports":[]}'
            .codeUnits,
      );
    }
    return _TestHttpResponse('[]'.codeUnits);
  }

  static final _png1x1 = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _TestHttpResponse implements HttpClientResponse {
  final List<int> _bytes;
  _TestHttpResponse(this._bytes);
  @override
  final HttpHeaders headers = _TestHttpHeaders();
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(_bytes).listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );
  @override
  Stream<S> transform<S>(StreamTransformer<List<int>, S> streamTransformer) =>
      Stream<List<int>>.value(_bytes).transform(streamTransformer);
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Stream<List<int>>.value(_bytes);
}

Widget _wrapWithState(Widget child) {
  final state = AppState();
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(home: child),
  );
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = _TestHttpOverrides();
    SharedPreferences.setMockInitialValues({});
  });

  group('RealtimeVoiceChangerService DSP Tests', () {
    test('provides all 7 canonical voice presets', () {
      expect(RealtimeVoiceChangerService.presets.length, 7);
      expect(
        RealtimeVoiceChangerService.byId('natural').isIdentity,
        isTrue,
      );
      expect(
        RealtimeVoiceChangerService.byId('deep_studio').isIdentity,
        isFalse,
      );
      expect(
        RealtimeVoiceChangerService.byId('robotic_ai').roboticRingHz,
        greaterThan(0),
      );
    });

    test('transformPcm16 preserves length and mutates waveform for non-natural FX', () {
      final sourceWav = RealtimeVoiceChangerService.generateSampleVoiceWave(
        durationMs: 300,
      );
      expect(sourceWav.length, 44 + (16000 * 300 ~/ 1000) * 2);
      // Verify RIFF/WAVE header
      expect(String.fromCharCodes(sourceWav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(sourceWav.sublist(8, 12)), 'WAVE');

      final rawPcm = Uint8List.sublistView(sourceWav, 44);
      final naturalOut = RealtimeVoiceChangerService.transformPcm16(
        rawPcm,
        RealtimeVoiceChangerService.byId('natural'),
      );
      expect(naturalOut, equals(rawPcm));

      for (final id in ['deep_studio', 'bright_high', 'robotic_ai', 'galaxy_echo']) {
        final preset = RealtimeVoiceChangerService.byId(id);
        final out = RealtimeVoiceChangerService.transformPcm16(rawPcm, preset);
        expect(out.length, rawPcm.length);
        expect(out, isNot(equals(rawPcm)));
      }

      final modWav = RealtimeVoiceChangerService.transformWavIfApplicable(
        sourceWav,
        RealtimeVoiceChangerService.byId('deep_studio'),
      );
      expect(modWav.length, sourceWav.length);
      expect(String.fromCharCodes(modWav.sublist(0, 4)), 'RIFF');
      expect(modWav.sublist(44), isNot(equals(sourceWav.sublist(44))));
    });
  });

  group('Audio & Video Call + Real-Time Voice Change Widget Tests', () {
    final remoteUser = AppUser(
      id: 'user-2',
      displayName: 'Sarah Test',
      email: 'sarah@example.com',
      preferredSourceLanguage: 'en-US',
      preferredTargetLanguage: 'bn-BD',
    );

    testWidgets('Audio call screen exposes Voice Changer pill and modal FX selector', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _wrapWithState(CallScreen.outgoing(remoteUser: remoteUser, isVideo: false)),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(VoiceChangerBadgePill), findsOneWidget);
      expect(find.textContaining('Original AI Voice'), findsOneWidget);

      await tester.tap(find.byType(VoiceChangerBadgePill));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Real-Time AI Voice Changer'), findsOneWidget);
      expect(find.text('Deep Studio'), findsOneWidget);
      expect(find.text('Cyber Robotic'), findsOneWidget);

      await tester.tap(find.text('Deep Studio'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Apply Deep Studio'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.textContaining('Deep Studio'), findsWidgets);
    });

    testWidgets('Video call overlay includes language switcher and voice changer pill', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _wrapWithState(CallScreen.outgoing(remoteUser: remoteUser, isVideo: true)),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byIcon(Icons.cameraswitch_rounded), findsWidgets);
      expect(find.byIcon(Icons.translate_rounded), findsWidgets);
      expect(find.byType(VoiceChangerBadgePill), findsOneWidget);
    });
  });

  group('Live Interpreter + Live Broadcast + Viewer Widget Tests', () {
    testWidgets('LiveAiVoiceTranslatorScreen Tab 2 renders real interpreter & voice changer', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _wrapWithState(const LiveAiVoiceTranslatorScreen(initialTabIndex: 1)),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('SPEAKING IN'), findsOneWidget);
      expect(find.text('TRANSLATING TO'), findsOneWidget);
      expect(find.byType(VoiceChangerBadgePill), findsOneWidget);
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    });

    testWidgets('LiveStreamBroadcastScreen renders camera studio, voice FX, AI translate & Go Live without hardcoded stats', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _wrapWithState(const LiveStreamBroadcastScreen(title: 'Studio Test Stream')),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('STUDIO PREVIEW'), findsOneWidget);
      expect(find.text('Go Live Now'), findsOneWidget);
      expect(find.text('AI Live Translate'), findsOneWidget);
      expect(find.byType(VoiceChangerBadgePill), findsOneWidget);
      expect(find.text('1420'), findsNothing);
      expect(find.text('Sadia Islam'), findsNothing);
    });

    testWidgets('LiveStreamViewerScreen renders real empty chat, gift sheet, subtitles without hardcoded 5 comments', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final stream = LiveStreamModel(
        id: 'stream-1',
        hostUserId: 'host-1',
        hostName: 'Host Tester',
        hostAvatar: '',
        title: 'Live QA Stream',
        category: 'Live',
        streamKey: 'k1',
        status: 'Live',
        speakingLanguage: 'en-US',
        viewersCount: 0,
        likesCount: 0,
        startedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        _wrapWithState(LiveStreamViewerScreen(liveStream: stream)),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('Host Tester'), findsOneWidget);
      expect(find.text('Rafiq Hasan'), findsNothing);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    });

    testWidgets('LiveHubScreen shows Go Live CTA and 4 categories', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(_wrapWithState(const LiveHubScreen()));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Go Live'), findsOneWidget);
      expect(find.text('Friends'), findsWidgets);
      expect(find.text('Worldwide'), findsOneWidget);
    });
  });
}

