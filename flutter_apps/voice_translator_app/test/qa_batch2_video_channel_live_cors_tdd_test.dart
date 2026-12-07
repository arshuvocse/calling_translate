import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/channel_profile_screen.dart';
import 'package:voice_translator_app/src/screens/full_video_player_screen.dart';
import 'package:voice_translator_app/src/screens/live_stream_viewer_screen.dart';
import 'package:voice_translator_app/src/screens/notifications_screen.dart';
import 'package:voice_translator_app/src/screens/shorts_feed_screen.dart';
import 'package:voice_translator_app/src/screens/video_feed_screen.dart';
import 'package:voice_translator_app/src/screens/video_notifications_sheet.dart';
import 'package:voice_translator_app/src/widgets/real_video_player_surface.dart';

final Uint8List _kTransparentImage = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44,
  0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D,
  0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42,
  0x60, 0x82,
]);

class _TestHttpOverrides extends HttpOverrides {
  final List<String> requestedUrls;
  _TestHttpOverrides(this.requestedUrls);

  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient(requestedUrls);
}

class _MockHttpClient implements HttpClient {
  final List<String> requestedUrls;
  _MockHttpClient(this.requestedUrls);

  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;
  @override
  void addCredentials(Uri url, String realm, HttpClientCredentials credentials) {}
  @override
  void addProxyCredentials(String host, int port, String realm, HttpClientCredentials credentials) {}
  @override
  set authenticate(Future<bool> Function(Uri url, String scheme, String? realm)? f) {}
  @override
  set authenticateProxy(Future<bool> Function(String host, int port, String scheme, String? realm)? f) {}
  @override
  set badCertificateCallback(bool Function(X509Certificate cert, String host, int port)? callback) {}
  @override
  void close({bool force = false}) {}
  @override
  set findProxy(String Function(Uri url)? f) {}
  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    requestedUrls.add('$method $url');
    return _MockHttpClientRequest();
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _MockHttpHeaders();
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;
  @override
  int contentLength = -1;
  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientResponse implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _kTransparentImage.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_kTransparentImage).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapApp(Widget child, {String token = 'real-jwt-token-qa'}) {
  final state = AppState()
    ..currentUser = AuthUser(
      userId: '11111111-1111-1111-1111-111111111111',
      displayName: 'QA User',
      email: 'qa@skayhigh.test',
      token: token,
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
    );
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(home: child),
  );
}

FullVideoModel _sampleVideo({String id = 'vid-1', bool isSaved = false}) {
  return FullVideoModel(
    id: id,
    authorId: 'author-1',
    channelId: 'ch-1',
    authorName: 'QA Creator',
    authorAvatar: '',
    channelName: 'QA Channel',
    channelHandle: '@qachannel',
    title: 'QA Test Video',
    description: 'Testing player fixes',
    category: 'Tech',
    videoUrl: '',
    thumbnailUrl: '',
    duration: '05:00',
    viewsCount: 42,
    likesCount: 7,
    commentsCount: 0,
    sharesCount: 0,
    createdAt: DateTime.now(),
    isSaved: isSaved,
    relatedVideos: [
      FullVideoModel(
        id: 'vid-2',
        authorId: 'author-2',
        channelId: 'ch-2',
        authorName: 'Second Creator',
        authorAvatar: '',
        channelName: 'Second Channel',
        channelHandle: '@second',
        title: 'Next Related Video',
        category: 'Tech',
        videoUrl: '',
        thumbnailUrl: '',
        duration: '03:00',
        viewsCount: 10,
        likesCount: 2,
        commentsCount: 0,
        sharesCount: 0,
        createdAt: DateTime.now(),
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requestedUrls = <String>[];
  String? copiedClipboardText;

  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides(requestedUrls);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channel in ['plugins.flutter.io/shared_preferences', 'dev.flutter.pigeon.shared_preferences']) {
      messenger.setMockMethodCallHandler(MethodChannel(channel), (call) async => {});
    }
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map?;
        copiedClipboardText = args?['text']?.toString();
      }
      return null;
    });
    SharedPreferences.setMockInitialValues({});
  });

  setUp(() {
    requestedUrls.clear();
    copiedClipboardText = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map?;
          copiedClipboardText = args?['text']?.toString();
        }
        return null;
      },
    );
  });

  group('Batch 2 TDD: Videos, Channels, Live TV & Zero i.pravatar.cc CORS', () {
    test('Models never synthesize i.pravatar.cc fallback URLs', () {
      final ch = ChannelModel.fromJson({'id': 'c1', 'userId': 'u1', 'name': 'C', 'handle': '@c'});
      final cmt = PostCommentModel.fromJson({'id': 'm1', 'postId': 'p1', 'userId': 'u1', 'content': 'hi'});
      final rep = CommentReplyModel.fromJson({'id': 'r1', 'commentId': 'm1', 'userId': 'u1', 'content': 're'});
      final vid = FullVideoModel.fromJson({'id': 'v1', 'authorId': 'u1', 'title': 'T'});
      final live = LiveStreamModel.fromJson({'id': 'l1', 'hostUserId': 'u1', 'title': 'L'});
      final lc = LiveChatMessageModel.fromJson({'id': 'lc1', 'senderId': 'u1', 'message': 'm'});
      final pl = PlaylistItemModel.fromJson({'id': 'pi1', 'videoId': 'v1'});
      final wh = WatchHistoryItemModel.fromJson({'id': 'wh1', 'videoId': 'v1'});
      final notif = NotificationModel.fromJson({'id': 'n1', 'userId': 'u1', 'title': 't', 'body': 'b'});
      final lb = LeaderboardEntryModel.fromJson({'rank': 1, 'creatorId': 'u1', 'name': 'N'});

      for (final url in [
        ch.avatarUrl ?? '',
        cmt.authorAvatar,
        rep.authorAvatar,
        vid.authorAvatar,
        live.hostAvatar,
        lc.senderAvatar,
        pl.thumbnailUrl,
        wh.thumbnailUrl,
        notif.actorAvatar ?? '',
        lb.avatarUrl,
      ]) {
        expect(url.contains('i.pravatar.cc'), isFalse, reason: 'Unexpected i.pravatar.cc in $url');
      }
    });

    testWidgets('FullVideoPlayerScreen keeps RealVideoPlayerSurface mounted in Audio-Only mode, updates Save, copies Share link, and removes 10.5M fake label', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(FullVideoPlayerScreen(video: _sampleVideo())));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('10.5M Subscribers'), findsNothing);
      expect(find.byType(RealVideoPlayerSurface), findsOneWidget);

      // Toggle Audio-Only mode -> player surface must stay mounted (Offstage) so audio keeps playing
      await tester.tap(find.text('Play Audio'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(RealVideoPlayerSurface, skipOffstage: false), findsOneWidget);

      // Tap Save -> icon updates to saved bookmark
      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byIcon(Icons.bookmark), findsOneWidget);

      // Tap Share -> Clipboard receives real video link
      await tester.tap(find.text('Share'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(copiedClipboardText, isNotNull);
      expect(copiedClipboardText, contains('vid-1'));
    });

    testWidgets('VideoNotificationsSheet does not render hardcoded fake Money Rules the World items', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const Scaffold(body: VideoNotificationsSheet())));
      await tester.pumpAndSettle();

      expect(find.textContaining('Money Rules the World'), findsNothing);
    });

    testWidgets('NotificationsScreen does not render hardcoded fake Ayesha Khan or i.pravatar.cc fallback', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const NotificationsScreen(), token: 'demo-token-qa'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Ayesha Khan'), findsNothing);
      expect(find.textContaining('No notifications right now'), findsOneWidget);
      expect(requestedUrls.any((u) => u.contains('i.pravatar.cc')), isFalse);
    });

    testWidgets('ChannelProfileScreen provides a back button and avoids i.pravatar.cc CORS requests', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const ChannelProfileScreen(channelId: 'ch-qa-1')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byTooltip('Back'), findsOneWidget);
      expect(requestedUrls.any((u) => u.contains('i.pravatar.cc')), isFalse);
    });

    testWidgets('ShortsFeedScreen Share button copies link to Clipboard', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      final short = QuickVideoModel(
        id: 'short-qa-1',
        authorId: 'u1',
        authorName: 'Short Creator',
        authorAvatar: '',
        title: 'QA Short',
        category: 'Shorts',
        videoUrl: '',
        thumbnailUrl: '',
        duration: '00:15',
        viewsCount: 10,
        likesCount: 1,
        commentsCount: 0,
        sharesCount: 0,
        createdAt: DateTime.now(),
      );
      await tester.pumpWidget(_wrapApp(ShortsFeedScreen(preloadedShorts: [short])));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 450));
      expect(copiedClipboardText, isNotNull);
      expect(copiedClipboardText, contains('short-qa-1'));
    });

    testWidgets('VideoFeedScreen exposes Series Search entry button', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const VideoFeedScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byTooltip('Search Series & Playlists'), findsOneWidget);
    });

    testWidgets('LiveStreamViewerScreen Follow calls API and Report Stream submits report', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      final stream = LiveStreamModel(
        id: '11111111-1111-1111-1111-222222222222',
        hostUserId: '11111111-1111-1111-1111-333333333333',
        hostName: 'Host QA',
        hostAvatar: '',
        title: 'Live QA Stream',
        category: 'General',
        thumbnailUrl: '',
        streamKey: 'k1',
        status: 'Live',
        visibility: 'Public',
        speakingLanguage: 'en-US',
        enableChat: true,
        allowComments: true,
        saveReplay: false,
        viewersCount: 1,
        likesCount: 0,
        startedAt: DateTime.now(),
      );
      await tester.pumpWidget(_wrapApp(LiveStreamViewerScreen(liveStream: stream)));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Follow'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(requestedUrls.any((u) => u.contains('/api/socialrelations/follow') || u.contains('/api/users/')), isTrue);

      requestedUrls.clear();
      await tester.tap(find.byIcon(Icons.more_horiz_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report Stream'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(requestedUrls.any((u) => u.contains('/api/reports')), isTrue);
    });
  });
}
