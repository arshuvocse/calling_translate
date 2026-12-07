import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/boost/boost_wallet_screen.dart';
import 'package:voice_translator_app/src/screens/create_unified_post_screen.dart';
import 'package:voice_translator_app/src/screens/creator_analytics_screen.dart';
import 'package:voice_translator_app/src/screens/deals/secure_deal_shell_screen.dart';
import 'package:voice_translator_app/src/screens/groups_screen.dart';
import 'package:voice_translator_app/src/screens/live_stream_broadcast_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_categories_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_profile_screen.dart';
import 'package:voice_translator_app/src/screens/pages_screen.dart';

final Uint8List _kTransparentImage = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44,
  0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D,
  0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42,
  0x60, 0x82,
]);

class _MockRule {
  final int statusCode;
  final List<int> body;
  _MockRule(this.statusCode, this.body);
}

class _RecordedRequest {
  final String method;
  final String url;
  _RecordedRequest(this.method, this.url);
}

class _Batch4BHttpOverrides extends HttpOverrides {
  final List<_RecordedRequest> requests = [];
  final Map<String, _MockRule> rules = {};

  void reset() {
    requests.clear();
    rules.clear();
  }

  _MockRule _match(Uri url) {
    final s = url.toString();
    for (final entry in rules.entries) {
      if (s.contains(entry.key)) return entry.value;
    }
    if (s.endsWith('.png') || s.endsWith('.jpg') || s.contains('unsplash.com')) {
      return _MockRule(200, _kTransparentImage);
    }
    return _MockRule(200, utf8.encode('[]'));
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) => _Batch4BHttpClient(this);
}

class _Batch4BHttpClient implements HttpClient {
  final _Batch4BHttpOverrides owner;
  _Batch4BHttpClient(this.owner);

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
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('PUT', url);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _Batch4BHttpRequest(owner, method, url);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Batch4BHttpRequest implements HttpClientRequest {
  final _Batch4BHttpOverrides owner;
  @override
  final String method;
  final Uri url;
  _Batch4BHttpRequest(this.owner, this.method, this.url);

  @override
  final HttpHeaders headers = _Batch4BHttpHeaders();
  @override
  Encoding encoding = utf8;
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;
  @override
  int contentLength = -1;

  @override
  void add(List<int> data) {}
  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }
  @override
  void write(Object? object) {}
  @override
  Future<HttpClientResponse> close() async {
    owner.requests.add(_RecordedRequest(method, url.toString()));
    final rule = owner._match(url);
    return _Batch4BHttpResponse(rule.statusCode, rule.body);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Batch4BHttpHeaders implements HttpHeaders {
  @override
  void forEach(void Function(String name, List<String> values) action) {}
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Batch4BHttpResponse implements HttpClientResponse {
  @override
  final int statusCode;
  final List<int> body;
  @override
  final HttpHeaders headers = _Batch4BHttpHeaders();
  @override
  bool get isRedirect => false;
  @override
  bool get persistentConnection => true;
  @override
  String get reasonPhrase => 'OK';
  @override
  List<RedirectInfo> get redirects => const [];
  _Batch4BHttpResponse(this.statusCode, this.body);

  @override
  int get contentLength => body.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(body).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapApp(Widget child, {String displayName = 'QA User'}) {
  final appState = AppState()
    ..currentUser = AuthUser(
      userId: '11111111-1111-1111-1111-111111111111',
      displayName: displayName,
      email: 'qa@skayhigh.test',
      token: 'real-jwt-token-qa',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
    );
  return ChangeNotifierProvider<AppState>.value(
    value: appState,
    child: MaterialApp(home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final httpMock = _Batch4BHttpOverrides();

  setUpAll(() {
    HttpOverrides.global = httpMock;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channel in ['plugins.flutter.io/shared_preferences', 'dev.flutter.pigeon.shared_preferences']) {
      messenger.setMockMethodCallHandler(MethodChannel(channel), (call) async => {});
    }
    SharedPreferences.setMockInitialValues({});
  });

  setUp(() {
    httpMock.reset();
  });

  group('Batch 4B TDD: Groups, Pages, Marketplace, Deals, Boost & Composer', () {
    testWidgets('GroupsScreen and PagesScreen do not seed hardcoded demo groups/pages when API returns empty', (tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrapApp(const GroupsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Dreamers Community'), findsNothing);

      await tester.pumpWidget(_wrapApp(const PagesScreen()));
      await tester.pumpAndSettle();
      expect(find.text("Kisma's Fashion House"), findsNothing);
    });

    testWidgets('MarketPlaceProfileScreen does not hardcode Kisma Begum when displayName is empty', (tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrapApp(const MarketPlaceProfileScreen(), displayName: ''));
      await tester.pumpAndSettle();
      expect(find.text('Kisma Begum'), findsNothing);
    });

    testWidgets('MarketPlaceCategoriesScreen filters categories by search query', (tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrapApp(const MarketPlaceCategoriesScreen()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Mobiles');
      await tester.pumpAndSettle();
      expect(find.textContaining('Mobiles'), findsAtLeastNWidgets(1));
      expect(find.text('Vehicles'), findsNothing);
    });

    testWidgets('BoostWalletScreen and CreatorAnalyticsScreen do not fabricate fake data on authenticated server failure', (tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      httpMock.rules['/api/boost'] = _MockRule(500, utf8.encode('{"error":"fail"}'));
      await tester.pumpWidget(_wrapApp(const BoostWalletScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('12.50'), findsNothing);

      httpMock.rules['/api/creator'] = _MockRule(500, utf8.encode('{"error":"fail"}'));
      await tester.pumpWidget(_wrapApp(const CreatorAnalyticsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('148500'), findsNothing);
    });

    testWidgets('SecureDealShellScreen does not display hardcoded \$532.45 balance', (tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrapApp(const SecureDealShellScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('\$532.45'), findsNothing);
    });

    testWidgets('CreateUnifiedPostScreen Live button opens LiveStreamBroadcastScreen', (tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrapApp(const CreateUnifiedPostScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.ensureVisible(find.text('Live'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Live'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LiveStreamBroadcastScreen), findsOneWidget);
    });
  });
}
