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
import 'package:voice_translator_app/src/models/user_profile_details.dart';
import 'package:voice_translator_app/src/screens/app_settings_screen.dart';
import 'package:voice_translator_app/src/screens/chat_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_profile_screen.dart';
import 'package:voice_translator_app/src/screens/profile/contact_basic_info_screen.dart';
import 'package:voice_translator_app/src/screens/profile/detailed_about_screen.dart';
import 'package:voice_translator_app/src/screens/settings/account_security_screen.dart';
import 'package:voice_translator_app/src/screens/settings/deactivate_delete_screen.dart';
import 'package:voice_translator_app/src/screens/settings/help_support_screen.dart';
import 'package:voice_translator_app/src/screens/settings/privacy_settings_screen.dart';
import 'package:voice_translator_app/src/screens/signal_chat_list_screen.dart';
import 'package:voice_translator_app/src/screens/story_editor_screen.dart';
import 'package:voice_translator_app/src/screens/story_viewer_screen.dart';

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
  final String body;
  _RecordedRequest(this.method, this.url, this.body);
}

class _ConfigurableHttpOverrides extends HttpOverrides {
  final List<_RecordedRequest> requests = [];
  final Map<String, _MockRule> rules = {};

  void reset() {
    requests.clear();
    rules.clear();
  }

  _MockRule _match(String method, Uri url) {
    final s = url.toString();
    for (final entry in rules.entries) {
      if (s.contains(entry.key)) {
        return entry.value;
      }
    }
    if (s.endsWith('.png') || s.endsWith('.jpg') || s.contains('unsplash.com')) {
      return _MockRule(200, _kTransparentImage);
    }
    return _MockRule(200, utf8.encode('{}'));
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) => _ConfigurableHttpClient(this);
}

class _ConfigurableHttpClient implements HttpClient {
  final _ConfigurableHttpOverrides owner;
  _ConfigurableHttpClient(this.owner);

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
    return _ConfigurableHttpRequest(owner, method, url);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ConfigurableHttpRequest implements HttpClientRequest {
  final _ConfigurableHttpOverrides owner;
  @override
  final String method;
  final Uri url;
  final List<int> _buffer = [];

  _ConfigurableHttpRequest(this.owner, this.method, this.url);

  @override
  final HttpHeaders headers = _ConfigurableHttpHeaders();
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
  void add(List<int> data) => _buffer.addAll(data);

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      _buffer.addAll(chunk);
    }
  }

  @override
  void write(Object? object) {
    _buffer.addAll(utf8.encode(object?.toString() ?? ''));
  }

  @override
  Future<HttpClientResponse> close() async {
    owner.requests.add(_RecordedRequest(method, url.toString(), utf8.decode(_buffer, allowMalformed: true)));
    final rule = owner._match(method, url);
    return _ConfigurableHttpResponse(rule.statusCode, rule.body);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ConfigurableHttpHeaders implements HttpHeaders {
  @override
  void forEach(void Function(String name, List<String> values) action) {}
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ConfigurableHttpResponse implements HttpClientResponse {
  @override
  final int statusCode;
  final List<int> body;
  @override
  final HttpHeaders headers = _ConfigurableHttpHeaders();
  @override
  bool get isRedirect => false;
  @override
  bool get persistentConnection => true;
  @override
  String get reasonPhrase => 'OK';
  @override
  List<RedirectInfo> get redirects => const [];
  _ConfigurableHttpResponse(this.statusCode, this.body);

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

Widget _wrapApp(Widget child, {AppState? state, String token = 'real-jwt-token-qa'}) {
  final appState = state ??
      (AppState()
        ..currentUser = AuthUser(
          userId: '11111111-1111-1111-1111-111111111111',
          displayName: 'QA User',
          email: 'qa@skayhigh.test',
          token: token,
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
  final httpMock = _ConfigurableHttpOverrides();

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

  group('Batch 4A TDD: Settings, Profile & Mesh/Chat/Stories Wiring', () {
    testWidgets('HelpSupportScreen Submit Report calls /api/reports and shows error on failure', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      httpMock.rules['/api/reports'] = _MockRule(500, utf8.encode('{"error":"fail"}'));
      await tester.pumpWidget(_wrapApp(const HelpSupportScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Report Problem'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).last, 'Translation audio stops after 30s');
      await tester.tap(find.text('Submit Report'));
      await tester.pumpAndSettle();

      expect(httpMock.requests.any((r) => r.method == 'POST' && r.url.contains('/api/reports')), isTrue);
      expect(find.text('Thank you! Your report has been submitted to support.'), findsNothing);
    });

    testWidgets('AccountSecurityScreen blocks demo Change Password and reverts 2FA toggle on HTTP 500', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      httpMock.rules['/api/users/settings'] = _MockRule(500, utf8.encode('{"error":"fail"}'));
      await tester.pumpWidget(_wrapApp(const AccountSecurityScreen(), token: 'demo-token-123'));
      await tester.pumpAndSettle();

      // Open Change Password as demo user -> must NOT fake success
      await tester.tap(find.text('Change Password'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'oldpass1');
      await tester.enterText(fields.at(1), 'newpass1');
      await tester.enterText(fields.at(2), 'newpass1');
      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();
      expect(find.text('Password updated successfully!'), findsNothing);
      Navigator.of(tester.element(find.text('Update'))).pop();
      await tester.pumpAndSettle();

      // Toggle 2FA as authenticated user when server returns 500 -> must NOT claim 2FA Enabled
      await tester.pumpWidget(_wrapApp(const AccountSecurityScreen(), token: 'real-jwt-token-qa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Two-Factor Authentication'));
      await tester.pumpAndSettle();
      expect(find.text('2FA Enabled'), findsNothing);
    });

    testWidgets('DeactivateDeleteScreen requires authenticated session before faking account deactivation', (tester) async {
      tester.view.physicalSize = const Size(1280, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrapApp(const DeactivateDeleteScreen(), token: 'demo-token-123'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Deactivate Account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'secret123');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Account Deactivated'), findsNothing);
    });

    testWidgets('ContactBasicInfoScreen sends valid JSON skillsJson to /api/users/profile', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1600));
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final profile = _profile();
      await tester.pumpWidget(_wrapApp(ContactBasicInfoScreen(profile: profile)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Phone'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '+8801711111111');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final updateReq = httpMock.requests.firstWhere((r) => r.url.contains('/api/users/profile'));
      final payload = jsonDecode(updateReq.body) as Map<String, dynamic>;
      final skillsRaw = payload['skillsJson']?.toString() ?? '';
      expect(() => jsonDecode(skillsRaw), returnsNormally);
    });

    testWidgets('DetailedAboutScreen live search filters Overview rows', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1600));
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrapApp(DetailedAboutScreen(profile: _profile())));
      await tester.pumpAndSettle();
      expect(find.text('Birthday'), findsAtLeastNWidgets(1));
      await tester.tap(find.byIcon(Icons.search_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Gender');
      await tester.pumpAndSettle();
      expect(find.text('Gender'), findsAtLeastNWidgets(1));
      expect(find.text('Birthday'), findsNothing);
    });

    testWidgets('MeshProfileScreen binds dynamic manager stats instead of hardcoded 5/24/3 and wires App Settings', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1600));
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrapApp(const MeshProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.text('24'), findsNothing);
      await tester.ensureVisible(find.text('App Settings'));
      await tester.tap(find.text('App Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(AppSettingsScreen), findsOneWidget);
    });

    testWidgets('SignalChatListScreen fetches real groups for Groups filter', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1600));
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      httpMock.rules['/api/groups'] = _MockRule(
        200,
        utf8.encode('[{"id":"g1","name":"Dhaka Translators","description":"Live sync","membersCount":4,"avatarUrl":""}]'),
      );
      await tester.pumpWidget(_wrapApp(const SignalChatListScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();
      expect(httpMock.requests.any((r) => r.url.contains('/api/groups')), isTrue);
      expect(find.text('Dhaka Translators'), findsOneWidget);
    });

    testWidgets('StoryEditorScreen does not fake publish success when server returns HTTP 500', (tester) async {
      tester.view.physicalSize = const Size(1280, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      httpMock.rules['/api/feed/stories'] = _MockRule(500, utf8.encode('{"error":"fail"}'));
      await tester.pumpWidget(_wrapApp(const StoryEditorScreen()));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.ensureVisible(find.text('Share to Story'));
      await tester.tap(find.text('Share to Story'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Your story was published successfully'), findsNothing);
    });

    testWidgets('StoryViewerScreen does not fake reply success when server returns HTTP 500', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1600));
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      httpMock.rules['/api/feed/stories'] = _MockRule(500, utf8.encode('{"error":"fail"}'));
      await tester.pumpWidget(_wrapApp(const StoryViewerScreen(storyId: 's1')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(find.byType(TextField).first, 'Nice view!');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Reply sent!'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('PrivacySettingsScreen reports failure on HTTP 500', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1600));
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      httpMock.rules['/api/users/settings'] = _MockRule(500, utf8.encode('{"error":"fail"}'));
      await tester.pumpWidget(_wrapApp(const PrivacySettingsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read Receipts'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Failed'), findsOneWidget);
    });

    testWidgets('ChatScreen Block User calls /api/socialrelations/block', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1600));
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final peer = AppUser(
        id: '22222222-2222-2222-2222-222222222222',
        displayName: 'Bob Peer',
        email: 'bob@skayhigh.test',
        preferredSourceLanguage: 'en-US',
        preferredTargetLanguage: 'bn-BD',
      );
      await tester.pumpWidget(_wrapApp(ChatScreen(remoteUser: peer)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(find.text('Block User'));
      await tester.pump(const Duration(milliseconds: 100));
      tester.widget<ListTile>(find.ancestor(of: find.text('Block User'), matching: find.byType(ListTile))).onTap!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(httpMock.requests.any((r) => r.url.contains('/api/socialrelations/block/${peer.id}')), isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });
}

UserProfileDetails _profile() => UserProfileDetails(
      name: 'QA Tester',
      gender: 'Female',
      birthday: 'Jan 1',
      relationshipStatus: 'Single',
      profileCategory: 'Engineer',
      work: 'SkayHigh Corp',
      education: 'MIT',
      currentAddress: 'Dhaka',
      permanentAddress: 'Sylhet',
      phone: '+8801700000000',
      email: 'qa@skayhigh.test',
      website: 'https://skayhigh.test',
    );
