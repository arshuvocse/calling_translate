import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/screens/app_settings_screen.dart';
import 'package:voice_translator_app/src/screens/settings/account_security_screen.dart';
import 'package:voice_translator_app/src/screens/settings/activity_log_screen.dart';
import 'package:voice_translator_app/src/screens/settings/blocked_users_screen.dart';
import 'package:voice_translator_app/src/screens/settings/data_storage_screen.dart';
import 'package:voice_translator_app/src/screens/settings/deactivate_delete_screen.dart';
import 'package:voice_translator_app/src/screens/settings/followers_following_screen.dart';
import 'package:voice_translator_app/src/screens/settings/help_support_screen.dart';
import 'package:voice_translator_app/src/screens/settings/notification_settings_screen.dart';
import 'package:voice_translator_app/src/screens/settings/post_reach_screen.dart';
import 'package:voice_translator_app/src/screens/settings/privacy_settings_screen.dart';

// Transparent 1x1 PNG bytes for network image mock in tests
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
  HttpClient createHttpClient(SecurityContext? context) {
    return _createMockImageHttpClient();
  }
}

HttpClient _createMockImageHttpClient() {
  final client = _MockHttpClient();
  return client;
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
  set findProxy(String Function(Uri url)? f) {}

  @override
  void close({bool force = false}) {}

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest();
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async => _MockHttpClientRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _MockHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientResponse implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _kTransparentImage.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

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
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _wrap(Widget child) {
  return ChangeNotifierProvider<AppState>(
    create: (_) => AppState(),
    child: MaterialApp(
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _TestHttpOverrides();

  testWidgets('AppSettingsScreen renders header, profile card, and all 10 categories', (tester) async {
    await tester.pumpWidget(_wrap(const AppSettingsScreen()));
    await tester.pump();

    // Verify Title & Profile Card
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('View your profile'), findsOneWidget);

    // Verify 10 Primary Categories
    expect(find.text('Account & Security'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Blocked Users'), findsOneWidget);
    expect(find.text('Followers & Following'), findsOneWidget);
    expect(find.text('Activity Log'), findsOneWidget);
    expect(find.text('Post Reach'), findsOneWidget);
    expect(find.text('Data & Storage'), findsOneWidget);
    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('Deactivate or Delete Account'), findsOneWidget);

    // Verify Bottom Navigation Bar
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Video'), findsOneWidget);
    expect(find.text('Friends'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('Live search filters categories correctly', (tester) async {
    await tester.pumpWidget(_wrap(const AppSettingsScreen()));
    await tester.pump();

    // Tap search icon
    await tester.tap(find.byIcon(Icons.search));
    await tester.pump();

    // Enter search text "Blocked"
    await tester.enterText(find.byType(TextField), 'Blocked');
    await tester.pump();

    // Should find Blocked Users and not Notifications
    expect(find.text('Blocked Users'), findsOneWidget);
    expect(find.text('Notifications'), findsNothing);
  });

  testWidgets('BlockedUsersScreen renders empty state and opens block sheet cleanly', (tester) async {
    await tester.pumpWidget(_wrap(const BlockedUsersScreen()));
    await tester.pump();

    expect(find.text('Blocked Users'), findsOneWidget);
    expect(find.text('Blocked People'), findsOneWidget);
    expect(find.text('No blocked users'), findsOneWidget);
    expect(find.text('Block Someone'), findsOneWidget);

    await tester.tap(find.text('Block Someone'));
    await tester.pumpAndSettle();

    expect(find.text('Search by name or username'), findsOneWidget);
  });

  testWidgets('PostReachScreen renders dynamic metrics with 0 fabricated defaults', (tester) async {
    await tester.pumpWidget(_wrap(const PostReachScreen()));
    await tester.pump();

    expect(find.text('Post Reach'), findsOneWidget);
    expect(find.text('Total Reach'), findsOneWidget);
    expect(find.text('12,450'), findsNothing);
    expect(find.text('+21% last 7 days'), findsNothing);
    expect(find.text('0'), findsWidgets);
    expect(find.text('Last 7 days'), findsOneWidget);
    expect(find.text('Top Posts'), findsWidgets);
    expect(find.text('Audience'), findsOneWidget);
  });

  testWidgets('FollowersFollowingScreen renders tabs and connections', (tester) async {
    await tester.pumpWidget(_wrap(const FollowersFollowingScreen()));
    await tester.pump();

    expect(find.text('Supporters & Supporting'), findsOneWidget);
    expect(find.textContaining('Supporters'), findsWidgets);
    expect(find.textContaining('Supporting'), findsWidgets);
  });

  testWidgets('AccountSecurityScreen and PrivacySettingsScreen render correctly', (tester) async {
    await tester.pumpWidget(_wrap(const AccountSecurityScreen()));
    await tester.pump();
    expect(find.text('Account & Security'), findsOneWidget);
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.text('Two-Factor Authentication'), findsOneWidget);
    expect(find.text('Login Activity'), findsOneWidget);

    await tester.pumpWidget(_wrap(const PrivacySettingsScreen()));
    await tester.pump();
    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('Who can see your posts'), findsOneWidget);
    expect(find.text('Who can contact you'), findsOneWidget);
    expect(find.text('Profile visibility'), findsOneWidget);
    expect(find.text('See your status'), findsOneWidget);
  });

  testWidgets('Notification, DataStorage, ActivityLog, and Deactivate screens render', (tester) async {
    await tester.pumpWidget(_wrap(const NotificationSettingsScreen()));
    await tester.pump();
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Push Notifications'), findsOneWidget);
    expect(find.text('Notification Preferences'), findsOneWidget);

    await tester.pumpWidget(_wrap(const DataStorageScreen()));
    await tester.pump();
    expect(find.text('Data & Storage'), findsOneWidget);
    expect(find.text('Clear Cache'), findsOneWidget);
    expect(find.text('Manage Data'), findsNothing); // It has Data Usage

    await tester.pumpWidget(_wrap(const ActivityLogScreen()));
    await tester.pump();
    expect(find.text('Activity Log'), findsOneWidget);
    expect(find.text('All Activity'), findsOneWidget);

    await tester.pumpWidget(_wrap(const DeactivateDeleteScreen()));
    await tester.pump();
    expect(find.text('Deactivate or Delete Account'), findsOneWidget);
    expect(find.text('Deactivate Account'), findsOneWidget);
    expect(find.text('Delete Account'), findsOneWidget);

    await tester.pumpWidget(_wrap(const HelpSupportScreen()));
    await tester.pump();
    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('Frequently Asked Questions'), findsOneWidget);
  });
}
