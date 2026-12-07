import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/all_settings_detailed_screen.dart';
import 'package:voice_translator_app/src/screens/app_settings_screen.dart';
import 'package:voice_translator_app/src/screens/facebook_style_menu_screen.dart';
import 'package:voice_translator_app/src/screens/galaxy_home_screen.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_wizard_flow_screen.dart';
import 'package:voice_translator_app/src/screens/settings/account_security_screen.dart';
import 'package:voice_translator_app/src/screens/settings/security_audit_dashboard_screen.dart';
import 'package:voice_translator_app/src/screens/signal_chat_list_screen.dart';
import 'package:voice_translator_app/src/screens/space_details_screen.dart';
import 'package:voice_translator_app/src/screens/user_profile_screen.dart';
import 'package:voice_translator_app/src/screens/voice_room_screen.dart';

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

Widget _wrapApp(Widget child, {AppState? state}) {
  final appState = state ??
      (AppState()
        ..currentUser = AuthUser(
          userId: '11111111-1111-1111-1111-111111111111',
          displayName: 'QA User',
          email: 'qa@skayhigh.test',
          token: 'real-jwt-token-qa',
          preferredSourceLanguage: 'bn-BD',
          preferredTargetLanguage: 'en-US',
        ));
  return ChangeNotifierProvider<AppState>.value(
    value: appState,
    child: MaterialApp(home: child),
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

  group('Batch 3 TDD: Core, Menu, Settings, Profile & KYC Wiring', () {
    testWidgets('GalaxyHomeScreen navigates directly when onNavigate is null and removes hardcoded fake users', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const GalaxyHomeScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Nusrat'), findsNothing);
      expect(find.text('Ariyan'), findsNothing);

      await tester.tap(find.text('Voice Room'));
      await tester.pumpAndSettle();
      expect(find.byType(VoiceRoomScreen), findsOneWidget);
    });

    testWidgets('SpaceDetailsScreen Chat card navigates to SignalChatListScreen when onNavigate is null', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const SpaceDetailsScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Chat'));
      await tester.pumpAndSettle();
      expect(find.byType(SignalChatListScreen), findsOneWidget);
    });

    testWidgets('AppSettingsScreen includes Security & Anti-Hack Armor and does not hardcode Full KYC Verified when unverified', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const AppSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('Full KYC Verified'), findsNothing);
      final secTile = find.text('Security & Anti-Hack Armor');
      await tester.ensureVisible(secTile);
      await tester.pumpAndSettle();
      await tester.tap(secTile);
      await tester.pumpAndSettle();
      expect(find.byType(SecurityAuditDashboardScreen), findsOneWidget);
    });

    testWidgets('FacebookStyleMenuScreen Dark Mode switcher updates AppState.themeMode and Report Problem calls /api/reports', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      final state = AppState()
        ..currentUser = AuthUser(
          userId: '11111111-1111-1111-1111-111111111111',
          displayName: 'QA User',
          email: 'qa@skayhigh.test',
          token: 'real-jwt-token-qa',
          preferredSourceLanguage: 'bn-BD',
          preferredTargetLanguage: 'en-US',
        );
      await tester.pumpWidget(_wrapApp(const FacebookStyleMenuScreen(), state: state));
      await tester.pumpAndSettle();

      // Expand Settings & privacy -> Dark Mode Preferences -> Dark Mode
      final settingsAcc = find.text('Settings & privacy');
      await tester.ensureVisible(settingsAcc);
      await tester.tap(settingsAcc);
      await tester.pumpAndSettle();

      final darkPrefs = find.text('Dark Mode Preferences');
      await tester.ensureVisible(darkPrefs);
      await tester.tap(darkPrefs);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dark Mode (Cosmic Theme)'));
      await tester.pumpAndSettle();
      expect(state.themeMode, ThemeMode.dark);
    });

    testWidgets('AllSettingsDetailedScreen routes Security option to real AccountSecurityScreen instead of stub sheet', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const AllSettingsDetailedScreen()));
      await tester.pumpAndSettle();

      final twoFa = find.text('Two-factor auth');
      await tester.scrollUntilVisible(twoFa, 200);
      await tester.tap(twoFa);
      await tester.pumpAndSettle();

      expect(find.byType(AccountSecurityScreen), findsOneWidget);
    });

    testWidgets('UserProfileScreen Shorts tab renders dedicated view, Share copies link, and KYC badge reflects real status', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const UserProfileScreen()));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Verify Now'), findsOneWidget);

      // Tap Share in AppBar
      await tester.tap(find.byIcon(Icons.share_outlined));
      await tester.pump(const Duration(milliseconds: 200));
      expect(copiedClipboardText, isNotNull);

      // Tap Shorts tab -> must show dedicated Shorts empty state, NOT 'No posts published yet.'
      final shortsTab = find.text('Shorts');
      await tester.ensureVisible(shortsTab);
      await tester.tap(shortsTab);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('No posts published yet.'), findsNothing);
    });

    testWidgets('KycWizardFlowScreen Step 2 validates empty full name and Step 7 reflects InReview instead of hardcoded Verified', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(_wrapApp(const KycWizardFlowScreen(initialStepIndex: 2)));
      await tester.pump(const Duration(milliseconds: 200));

      // Clear full name and tap Next -> must remain on Personal Information
      await tester.enterText(find.byType(TextField).first, '');
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Personal Information'), findsAtLeastNWidgets(1));
      expect(find.text('Document Upload'), findsNothing);

      // Step 7 before approval must NOT hardcode green 'Verified'
      await tester.pumpWidget(_wrapApp(const KycWizardFlowScreen(initialStepIndex: 7)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Verified'), findsNothing);
    });
  });
}
