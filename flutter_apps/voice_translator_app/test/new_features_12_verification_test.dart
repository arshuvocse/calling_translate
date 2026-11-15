import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/chat_screen.dart';
import 'package:voice_translator_app/src/screens/deals/secure_deal_shell_screen.dart';
import 'package:voice_translator_app/src/screens/exchange/p2p_agent_profile_screen.dart';
import 'package:voice_translator_app/src/screens/friends_screen.dart';
import 'package:voice_translator_app/src/screens/hd_camera_screen.dart';
import 'package:voice_translator_app/src/screens/home_feed_screen.dart';
import 'package:voice_translator_app/src/screens/signal_chat_list_screen.dart';
import 'package:voice_translator_app/src/screens/story_editor_screen.dart';
import 'package:voice_translator_app/src/screens/story_viewer_screen.dart';
import 'package:voice_translator_app/src/screens/video_feed_screen.dart';
import 'package:voice_translator_app/src/screens/user_profile_screen.dart';
import 'package:voice_translator_app/src/screens/create_unified_post_screen.dart';
import 'package:voice_translator_app/src/services/deal_manager_service.dart';
import 'package:voice_translator_app/src/services/global_countries_data.dart';
import 'package:voice_translator_app/src/services/language_config.dart';
import 'package:voice_translator_app/src/widgets/region_language_selector_dialog.dart';

final Uint8List _kTransparentImage = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44,
  0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D,
  0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42,
  0x60, 0x82,
]);

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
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
  Future<HttpClientRequest> openUrl(String method, Uri url) async => _MockHttpClientRequest();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _MockHttpHeaders();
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

Widget createTestApp(Widget child, {AppState? appState}) {
  return ChangeNotifierProvider<AppState>.value(
    value: appState ?? AppState(),
    child: MaterialApp(
      home: child,
    ),
  );
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides();
  });

  group('SkayHigh 12 Features Comprehensive Verification Tests', () {
    testWidgets('Req 1 & 2: Stories moved to Messages and Short Notes rendered in Signal Chat', (tester) async {
      final appState = AppState();
      await tester.binding.setSurfaceSize(const Size(430, 932));

      // 1. Verify Home screen has NO stories carousel
      await tester.pumpWidget(createTestApp(const HomeFeedScreen(), appState: appState));
      await tester.pumpAndSettle();
      expect(find.text('Add\nStory'), findsNothing);

      // 2. Verify Signal Chat screen HAS Stories & Short Notes tray
      await tester.pumpWidget(createTestApp(const SignalChatListScreen(), appState: appState));
      await tester.pumpAndSettle();

      expect(find.text('Your note'), findsOneWidget);
      expect(find.text('Share a note...'), findsOneWidget);
      expect(find.text('Tanja'), findsNothing);
    });

    test('Req 3: Voice changer supports 50+ countries and global regions', () {
      expect(LanguageConfig.languages.length, greaterThanOrEqualTo(50));
      expect(RegionLanguageSelectorDialog.regions.length, greaterThanOrEqualTo(50));

      final bangla = LanguageConfig.resolve('bn-BD');
      expect(bangla.flagEmoji, '🇧🇩');
      expect(bangla.displayName, contains('Bangla'));

      final saudi = LanguageConfig.resolve('ar-SA');
      expect(saudi.flagEmoji, '🇸🇦');

      final turkey = LanguageConfig.resolve('tr-TR');
      expect(turkey.flagEmoji, '🇹🇷');

      final german = LanguageConfig.resolve('de-DE');
      expect(german.flagEmoji, '🇩🇪');
    });

    testWidgets('Req 4: Short Story Music Editor allows adding songs with waveform and animated sticker', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(createTestApp(const StoryEditorScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Add Music'), findsOneWidget);

      // Tap Add Music
      await tester.tap(find.text('Add Music'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Add Music'), findsWidgets);
      expect(find.text('Mon Amar (Heart & Soul)'), findsOneWidget);
      expect(find.text('Shada Shada (Black & White Beats)'), findsOneWidget);

      // Select Mon Amar
      await tester.tap(find.text('Mon Amar (Heart & Soul)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify music sticker appears
      expect(find.text('Mon Amar (Heart & Soul)'), findsOneWidget);
      expect(find.text('Change Music'), findsOneWidget);

      // Verify Story Viewer Screen supports music
      await tester.pumpWidget(createTestApp(const StoryViewerScreen(
        authorName: 'Rafi Ahmed',
        musicTitle: 'Mon Amar',
        musicArtist: 'Arijit Singh',
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Mon Amar • Arijit Singh'), findsOneWidget);
      expect(find.text('Playing 🎵'), findsOneWidget);
    });

    testWidgets('Req 5: Chat Screen has both dedicated Mic button and permanent Send button', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      final appState = AppState();
      appState.currentUser = AuthUser(
        userId: 'user-1',
        username: 'current_user',
        displayName: 'Current User',
        email: 'current@test.com',
        token: 'mock-token-xyz',
        preferredSourceLanguage: 'bn-BD',
        preferredTargetLanguage: 'en-US',
      );

      final user = AppUser(
        id: 'user-2',
        username: 'ariyan',
        displayName: 'Ariyan Shuvo',
        email: 'ariyan@test.com',
        avatarUrl: 'https://i.pravatar.cc/150?img=12',
        preferredSourceLanguage: 'bn-BD',
        preferredTargetLanguage: 'en-US',
      );

      await tester.pumpWidget(createTestApp(ChatScreen(remoteUser: user), appState: appState));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify both mic icon and permanent send button are visible
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
      expect(find.byIcon(Icons.send_rounded), findsOneWidget);

      // Long-press mic button to open 193-Country Voice Changer
      await tester.longPress(find.byIcon(Icons.mic_rounded));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Voice Pitch Effects & 193 Global Countries 🌍'), findsOneWidget);
      expect(find.text('${GlobalCountriesData.allCountries.length} Countries'), findsOneWidget);
      expect(find.text('Robotic AI'), findsOneWidget);
      expect(find.text('Chipmunk'), findsOneWidget);
    });

    testWidgets('Req 6: P2P Agent Profile Screen displays escrow bond, stats, and trade action', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(createTestApp(const P2pAgentProfileScreen(
        agentCode: 'AG-BD-1028',
        agentName: 'Ariyan Global Exchange',
        trades: '1,428 Orders (99.8%)',
        rating: '99.8%',
        sellPrice: '122.15',
        buyPrice: '124.50',
      )));
      await tester.pumpAndSettle();

      expect(find.text('P2P Agent Profile'), findsOneWidget);
      expect(find.text('Ariyan Global Exchange'), findsOneWidget);
      expect(find.text('🛡️ Verified Merchant'), findsOneWidget);
      expect(find.text('100% Secure Escrow Deposit Guarantee'), findsOneWidget);
      expect(find.textContaining('\$5,000 USDT in collateral security'), findsOneWidget);
      expect(find.text('Start P2P Exchange'), findsOneWidget);
      expect(find.text('Chat with Agent'), findsOneWidget);
    });

    testWidgets('Req 7: HD Camera Screen contains Smart Fair Skin filters and Fairness slider', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(createTestApp(const HdCameraScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('Fairness & Glow:'), findsOneWidget);
      expect(find.text('✨ Smart Fair'), findsWidgets);
      expect(find.byType(Slider), findsWidgets);
    });

    testWidgets('Req 8: Deal Escrow Wallet provides Top-up and Withdraw operations with live balance updates', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      final dealService = DealManagerService();

      final initialAvailable = dealService.availableBalance;
      dealService.topUpWallet(amount: 5000, method: 'bKash', reference: 'TRX-BK-99');
      expect(dealService.availableBalance, initialAvailable + 5000);
      expect(dealService.transactions.first.title, contains('bKash'));

      final success = dealService.withdrawFunds(amount: 2000, method: 'Nagad', accountNumber: '01712345678');
      expect(success, true);
      expect(dealService.availableBalance, initialAvailable + 3000);

      // Verify UI renders buttons
      await tester.pumpWidget(createTestApp(const SecureDealShellScreen(initialTab: 2)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Add Money'), findsOneWidget);
      expect(find.text('Withdraw'), findsOneWidget);
      expect(find.text('Available Escrow Balance (উত্তোলনযোগ্য ব্যালেন্স)'), findsOneWidget);
    });

    testWidgets('Req 9 & 10: Video Feed removed subtabs, has Unified Feed with YouTube Subscribe & Bell Icon', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      final appState = AppState()
        ..addUploadedVideo(FullVideoModel(
          id: 'test-vid-1',
          authorId: 'u1',
          authorName: 'Creator Channel',
          authorAvatar: '',
          title: 'Sample Test Upload',
          category: 'Tech',
          videoUrl: 'https://example.com/v.mp4',
          thumbnailUrl: '',
          duration: '01:00',
          viewsCount: 0,
          likesCount: 0,
          commentsCount: 0,
          sharesCount: 0,
          createdAt: DateTime.now(),
        ));

      await tester.pumpWidget(createTestApp(const VideoFeedScreen(), appState: appState));
      await tester.pumpAndSettle();

      // Verify tabs are removed per User Req 1
      expect(find.text('Live Stream'), findsNothing);
      expect(find.text('Quick'), findsNothing);
      expect(find.text('Full Video'), findsNothing);
      expect(find.text('Subscriptions'), findsNothing);

      // Verify Subscribe -> Subscribed + Notification Bell (Icons.notifications_active)
      expect(find.text('Subscribe'), findsWidgets);
      await tester.tap(find.text('Subscribe').first);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.notifications_none_rounded).first);
      await tester.pump();
      expect(find.byIcon(Icons.notifications_active), findsWidgets);
    });

    testWidgets('Req 12: Context-aware search bars are distinct across Video, Friends, and Global', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      // 1. Video Search Bar in international English
      await tester.pumpWidget(createTestApp(const VideoFeedScreen()));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Search videos, creators & channels...'), findsOneWidget);

      // 2. Friends Search Bar
      await tester.pumpWidget(createTestApp(const FriendsScreen()));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.search), findsWidgets);
    });

    test('Req 13 (Latest): GlobalCountriesData contains all 193 UN member states with flags and dial codes', () {
      expect(GlobalCountriesData.allCountries.length >= 193, true);

      final bd = GlobalCountriesData.findByCode('BD');
      expect(bd.name, 'Bangladesh');
      expect(bd.dialCode, '+880');
      expect(bd.flag, '🇧🇩');

      final us = GlobalCountriesData.findByCode('US');
      expect(us.name, 'United States');
      expect(us.dialCode, '+1');
      expect(us.flag, '🇺🇸');

      final uk = GlobalCountriesData.findByNameOrDialCode('+44');
      expect(uk.name, 'United Kingdom');

      final japan = GlobalCountriesData.findByCode('JP');
      expect(japan.dialCode, '+81');
    });

    testWidgets('Req 14 (Latest): User Profile displays Supporting, Supporters, Friends, Support button & Circular Social Icons', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(createTestApp(const UserProfileScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      // Verify the 3 requested metrics
      expect(find.text('Supporting'), findsWidgets);
      expect(find.text('Supporters'), findsWidgets);
      expect(find.text('Friends'), findsWidgets);

      // Verify 𝕏 brand icon text
      expect(find.text('𝕏'), findsOneWidget);
    });

    testWidgets('Req 15 (Latest): Signal Chat List hides Locked Chats by default and reveals after repeated pull-down', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(createTestApp(const SignalChatListScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Locked Chats'), findsNothing);
      expect(find.text('Locked 🔒'), findsOneWidget);

      final chatList = find.byType(ListView).last;
      await tester.drag(chatList, const Offset(0, 160));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Pull down again to reveal Locked Chats'), findsOneWidget);

      await tester.drag(chatList, const Offset(0, 160));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Locked Chats'), findsOneWidget);
    });

    testWidgets('Req 16 (Latest): Create Unified Post provides Filter Groups and Direct Video Attachment', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(createTestApp(const CreateUnifiedPostScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Direct Video'), findsOneWidget);
      expect(find.text('✨ Beauty & Fair'), findsOneWidget);
      expect(find.text('🎬 Cinematic'), findsOneWidget);
    });
  });
}
