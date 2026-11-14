import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/live_stream_broadcast_screen.dart';
import 'package:voice_translator_app/src/screens/live_stream_viewer_screen.dart';

class TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientResponse implements HttpClientResponse {
  static final _transparentImage = [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ];

  @override
  int get statusCode => 200;
  @override
  int get contentLength => _transparentImage.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
      {Function? onError, void Function()? onDone, bool? cancelOnError}) {
    return Stream<List<int>>.fromIterable([_transparentImage]).listen(onData,
        onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = TestHttpOverrides();

  Widget createTestWidget(Widget child) {
    final appState = AppState();
    appState.currentUser = AuthUser(
      userId: 'test-user-id',
      displayName: 'Md Babu Sarder',
      email: 'babu@example.com',
      token: 'mock-token',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
    );

    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: MaterialApp(
        home: child,
      ),
    );
  }

  group('Live Stream Broadcast & Viewer Tests (FB / TikTok Style Gifts & Likes)', () {
    testWidgets('1. LiveStreamBroadcastScreen mounts with studio preview, speaking language, voice FX, and Go Live CTA', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          const LiveStreamBroadcastScreen(title: '🔴 SkayHigh Live Broadcast'),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LiveStreamBroadcastScreen), findsOneWidget);
      expect(find.textContaining('bn-BD'), findsWidgets);
      expect(find.text('STUDIO PREVIEW'), findsOneWidget);
      expect(find.text('Go Live Now'), findsOneWidget);
      expect(find.textContaining('⭐ 1450'), findsNothing);
    });

    testWidgets('2. LiveStreamViewerScreen renders Live header, model-backed reaction count, floating reaction, and opens Gift Drawer', (tester) async {
      final mockStream = LiveStreamModel(
        id: 'stream-1',
        hostUserId: 'host-123',
        hostName: 'Sadia Islam',
        hostAvatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100',
        title: 'Exploring Nature & AI Translation',
        category: 'Travel',
        streamKey: 'stream-key-123',
        speakingLanguage: 'bn-BD',
        status: 'Live',
        viewersCount: 250,
        likesCount: 0,
        startedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        createTestWidget(
          LiveStreamViewerScreen(liveStream: mockStream),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LiveStreamViewerScreen), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('Sadia Islam'), findsOneWidget);

      // Verify model-backed reaction Heart Counter (starts at mockStream.likesCount == 0)
      expect(find.text('0'), findsOneWidget);

      // Tap Heart button to trigger reaction
      final heartButton = find.byIcon(Icons.favorite);
      expect(heartButton, findsOneWidget);
      await tester.tap(heartButton);
      await tester.pump();
      expect(find.text('1'), findsOneWidget); // incremented cleanly from model!

      // Open Gift Drawer (Giftcard / Star rounded icon)
      final giftButton = find.byIcon(Icons.star_rounded);
      expect(giftButton, findsWidgets);
      await tester.tap(giftButton.first);
      await tester.pumpAndSettle();

      // Verify Gift Drawer items (Rose, Chocolate, Love Heart, Sports Car, etc.)
      expect(find.text('Send Live Gift to Sadia Islam'), findsOneWidget);
      expect(find.text('Rose'), findsOneWidget);
      expect(find.text('Chocolate'), findsOneWidget);
      expect(find.text('Love Heart'), findsOneWidget);
      expect(find.text('Sports Car'), findsOneWidget);

      // Tap Rose (costs 10 Stars)
      await tester.tap(find.text('Rose'));
      await tester.pump();

      // Verify Gift Banner appears on screen
      expect(find.textContaining('sent Rose!'), findsOneWidget);
      expect(find.textContaining('10 Stars to Sadia Islam'), findsOneWidget);

      // Advance timers to complete gift banner and particle timers
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
