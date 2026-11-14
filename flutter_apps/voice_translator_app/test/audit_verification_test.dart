import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/main_shell_screen.dart';
import 'package:voice_translator_app/src/screens/call_screen.dart';

class TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest(url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) async => _MockHttpClientRequest(url);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async => _MockHttpClientRequest(url);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _headers = {
    'content-type': ['application/json; charset=utf-8'],
  };

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _headers.forEach(action);
  }

  @override
  List<String>? operator [](String name) => _headers[name.toLowerCase()];

  @override
  String? value(String name) => _headers[name.toLowerCase()]?.first;

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _headers.putIfAbsent(name.toLowerCase(), () => []).add(value.toString());
  }

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _headers[name.toLowerCase()] = [value.toString()];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientRequest implements HttpClientRequest {
  final Uri? url;
  _MockHttpClientRequest([this.url]);

  @override
  final HttpHeaders headers = _MockHttpHeaders();
  @override
  void add(List<int> data) {}
  @override
  void write(Object? obj) {}
  @override
  Future addStream(Stream<List<int>> stream) async {}
  @override
  Future<HttpClientResponse> close() async {
    final path = url?.path.toLowerCase() ?? '';
    final host = url?.host.toLowerCase() ?? '';
    if (path.endsWith('.png') || path.endsWith('.jpg') || path.endsWith('.jpeg') || host.contains('pravatar') || host.contains('unsplash')) {
      return _MockHttpClientResponse(_MockHttpClientResponse._transparentImage);
    }
    return _MockHttpClientResponse('[]'.codeUnits);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientResponse implements HttpClientResponse {
  final List<int> _bytes;
  @override
  final HttpHeaders headers = _MockHttpHeaders();

  _MockHttpClientResponse([List<int>? bytes]) : _bytes = bytes ?? _transparentImage;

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
  String get reasonPhrase => 'OK';
  @override
  bool get isRedirect => false;
  @override
  bool get persistentConnection => false;
  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];
  @override
  int get contentLength => _bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
      {Function? onError, void Function()? onDone, bool? cancelOnError}) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(onData,
        onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = TestHttpOverrides();

  group('Audit & QA Verification Tests', () {
    test('AppState properly resets and initializes defaults on clear session', () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      expect(state.initialized, isFalse);
      expect(state.isAuthenticated, isFalse);
      expect(state.currentUser, isNull);

      await state.restoreSession();

      expect(state.initialized, isTrue);
      expect(state.isAuthenticated, isFalse);
      expect(state.users, isEmpty);
      expect(state.rooms, isEmpty);
      expect(state.spaces, isEmpty);
      expect(state.myChannel, isNull);
    });

    test('AppState maintains uploaded videos correctly in memory', () {
      final state = AppState();
      expect(state.uploadedVideos, isEmpty);

      final video = FullVideoModel(
        id: 'vid-test-1',
        title: 'Test AI Video',
        description: 'Testing video pipeline',
        videoUrl: 'https://example.com/video.mp4',
        thumbnailUrl: 'https://example.com/thumb.jpg',
        authorId: 'u-1',
        authorName: 'Tester',
        authorAvatar: 'https://example.com/avatar.jpg',
        category: 'Tech',
        duration: '02:00',
        viewsCount: 10,
        likesCount: 5,
        commentsCount: 2,
        sharesCount: 1,
        createdAt: DateTime.now(),
      );

      state.addUploadedVideo(video);

      expect(state.uploadedVideos.length, equals(1));
      expect(state.uploadedVideos.first.id, equals('vid-test-1'));
    });

    testWidgets('MainShellScreen renders navigation bar and PopScope back handling', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_user': '{"userId":"u1","displayName":"Babu","email":"babu@test.com","token":"mock-token","preferredSourceLanguage":"bn","preferredTargetLanguage":"en"}'
      });

      final state = AppState();
      await state.restoreSession();

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MainShellScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find bottom navigation bar items
      expect(find.byType(BottomAppBar), findsOneWidget);
      expect(find.text('AI Translate'), findsOneWidget);
      expect(find.text('Shorts'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is PopScope), findsOneWidget);
    });

    test('models.dart ChatMessage handles null values and empty keys safely', () {
      final msg = ChatMessage.fromMap({
        '': 'empty_key_val',
        'id': 'msg-1',
        'senderUserId': 'user-1',
        'recipientUserId': 'user-2',
        'message': 'Hello test',
        'createdAt': DateTime.now().toIso8601String(),
      });

      expect(msg.id, equals('msg-1'));
      expect(msg.senderUserId, equals('user-1'));
      expect(msg.recipientUserId, equals('user-2'));
      expect(msg.message, equals('Hello test'));
    });

    test('AppState setErrorMessage updates state and notifies listeners', () {
      final state = AppState();
      var notified = false;
      state.addListener(() => notified = true);

      state.setErrorMessage('Invalid credentials');
      expect(state.error, equals('Invalid credentials'));
      expect(notified, isTrue);

      state.setErrorMessage(null);
      expect(state.error, isNull);
    });

    testWidgets('CallScreen outgoing and incoming initialize properly', (WidgetTester tester) async {
      final state = AppState();
      state.currentUser = AuthUser(
        userId: 'caller-1',
        displayName: 'Sender User',
        email: 'sender@test.com',
        token: 'test-token',
        preferredSourceLanguage: 'bn-BD',
        preferredTargetLanguage: 'en-US',
      );

      final remoteUser = AppUser(
        id: 'remote-1',
        displayName: 'Receiver User',
        email: 'receiver@test.com',
        preferredSourceLanguage: 'en-US',
        preferredTargetLanguage: 'bn-BD',
      );

      final outgoingScreen = CallScreen.outgoing(
        remoteUser: remoteUser,
        isVideo: false,
      );

      expect(outgoingScreen.isIncoming, isFalse);
      expect(outgoingScreen.remoteUser.displayName, equals('Receiver User'));

      final incomingScreen = CallScreen.incoming(
        remoteUser: remoteUser,
        incomingCallSessionId: 'session-xyz',
        incomingCallerName: 'Receiver User',
        incomingSourceLanguage: 'en-US',
        incomingTargetLanguage: 'bn-BD',
        isVideo: true,
      );

      expect(incomingScreen.isIncoming, isTrue);
      expect(incomingScreen.incomingCallSessionId, equals('session-xyz'));
    });
  });
}

