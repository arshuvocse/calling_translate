import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/community/community_announcements_screen.dart';
import 'package:voice_translator_app/src/screens/facebook_style_menu_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_create_listing_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_models.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_product_detail_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_shell_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_map_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_nearby_radar_screen.dart';
import 'package:voice_translator_app/src/screens/nexora_universe_screen.dart';
import 'package:voice_translator_app/src/screens/signal_chat_list_screen.dart';
import 'package:voice_translator_app/src/screens/story_viewer_screen.dart';
import 'package:voice_translator_app/src/services/mesh_network_manager.dart';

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

Widget _wrapApp(Widget child) {
  final state = AppState()
    ..currentUser = AuthUser(
      userId: '11111111-1111-1111-1111-111111111111',
      displayName: 'QA User',
      email: 'qa@skayhigh.test',
      token: 'demo-token-qa',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
    );
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requestedUrls = <String>[];

  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides(requestedUrls);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channel in ['plugins.flutter.io/shared_preferences', 'dev.flutter.pigeon.shared_preferences']) {
      messenger.setMockMethodCallHandler(MethodChannel(channel), (call) async => {});
    }
    SharedPreferences.setMockInitialValues({});
  });

  setUp(() {
    requestedUrls.clear();
  });

  group('Batch 1 TDD: Security, Crash Guards & Navigation Contracts', () {
    testWidgets('SignalChatListScreen Locked Chats rejects empty and wrong 4-digit PINs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const SignalChatListScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byTooltip('Locked Chats (WhatsApp Chat Lock)'));
      await tester.pumpAndSettle();

      // Empty PIN must NOT unlock
      await tester.tap(find.text('Unlock'));
      await tester.pump();
      expect(find.textContaining('unlocked successfully'), findsNothing);

      // Wrong 4-digit PIN '9999' must NOT unlock
      await tester.enterText(find.byType(TextField).last, '9999');
      await tester.tap(find.text('Unlock'));
      await tester.pump();
      expect(find.textContaining('unlocked successfully'), findsNothing);

      // Correct default PIN '1234' MUST unlock
      await tester.enterText(find.byType(TextField).last, '1234');
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.textContaining('unlocked successfully'), findsOneWidget);
    });

    testWidgets('NexoraUniverseScreen Secret Vault rejects empty and wrong PINs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const NexoraUniverseScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      final vaultFinder = find.text('Secret Vault');
      await tester.ensureVisible(vaultFinder);
      await tester.tap(vaultFinder);
      await tester.pump(const Duration(milliseconds: 300));

      // Empty PIN must NOT unlock
      await tester.tap(find.text('Unlock'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Secret Vault Unlocked'), findsNothing);

      // Wrong 4-digit PIN must NOT unlock
      await tester.enterText(find.byType(TextField).last, '9999');
      await tester.tap(find.text('Unlock'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Secret Vault Unlocked'), findsNothing);

      // Correct PIN '1234' unlocks
      await tester.enterText(find.byType(TextField).last, '1234');
      await tester.tap(find.text('Unlock'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Secret Vault Unlocked'), findsOneWidget);
    });

    testWidgets('MarketPlaceProductDetailScreen handles empty images list without RangeError', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      final listing = MarketListingModel(
        id: 'test-empty-img',
        title: 'No Image Item',
        price: 500,
        category: 'Electronics & Computers',
        location: 'Dhaka',
        description: 'Testing empty images guard',
        images: const [],
        sellerId: 'seller-1',
        sellerName: 'Test Seller',
        sellerAvatar: '',
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(_wrapApp(MarketPlaceProductDetailScreen(product: listing)));
      await tester.pumpAndSettle();

      // Open Make Secure Deal modal which previously indexed _product.images[0]
      await tester.tap(find.text('Make Secure Deal'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('MarketPlaceCreateListingScreen handles unknown editing category safely', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      final legacyListing = MarketListingModel(
        id: 'legacy-1',
        title: 'Legacy Category Item',
        price: 250,
        category: 'Unlisted Legacy Category',
        location: 'Dhaka',
        description: 'Testing DropdownButton safety',
        images: const [],
        sellerId: 'me',
        sellerName: 'QA User',
        sellerAvatar: '',
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(_wrapApp(MarketPlaceCreateListingScreen(editingListing: legacyListing)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('MarketPlaceShellScreen Categories & Profile back buttons switch to Home tab instead of popping shell', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(
        _wrapApp(
          Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const MarketPlaceShellScreen())),
                child: const Text('Open Market'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Market'));
      await tester.pumpAndSettle();
      expect(find.byType(MarketPlaceShellScreen), findsOneWidget);

      // Switch to Categories tab and tap AppBar back
      await tester.tap(find.text('Categories').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded).first);
      await tester.pumpAndSettle();
      expect(find.byType(MarketPlaceShellScreen), findsOneWidget);

      // Switch to Profile tab and tap AppBar back
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded).last);
      await tester.pumpAndSettle();
      expect(find.byType(MarketPlaceShellScreen), findsOneWidget);
    });

    testWidgets('StoryViewerScreen handles empty storyImages safely without RangeError', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const StoryViewerScreen(storyImages: [])));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });

    testWidgets('FacebookStyleMenuScreen Events tile does not fire non-GUID global-events API request', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const FacebookStyleMenuScreen()));
      await tester.pumpAndSettle();

      final eventsFinder = find.text('Events');
      await tester.ensureVisible(eventsFinder);
      await tester.tap(eventsFinder);
      await tester.pumpAndSettle();

      expect(requestedUrls.any((u) => u.contains('global-events/announcements')), isFalse);
    });

    testWidgets('CommunityAnnouncementsScreen skips API call when communityId is not a valid GUID', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const CommunityAnnouncementsScreen(communityId: 'global-events')));
      await tester.pumpAndSettle();

      expect(requestedUrls.any((u) => u.contains('global-events/announcements')), isFalse);
    });

    testWidgets('MeshNearbyRadarScreen and MeshMapScreen handle peer with empty name safely', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      final manager = MeshNetworkManager.instance;
      manager.debugIngestPacket('{"kind":"mesh_ping","nodeId":"empty-peer-1","name":"","lat":23.81,"lng":90.41}');

      await tester.pumpWidget(_wrapApp(const MeshNearbyRadarScreen()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(_wrapApp(const MeshMapScreen()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
  });
}
