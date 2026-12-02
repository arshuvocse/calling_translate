import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_history_screen.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_intro_landing_screen.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_settings_screen.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_wizard_flow_screen.dart';

final Uint8List _kTransparentImage = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D,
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

  testWidgets('KycIntroLandingScreen renders glowing globe, title, and buttons', (tester) async {
    await tester.pumpWidget(_wrap(const KycIntroLandingScreen()));
    await tester.pump();

    expect(find.text('Verify Your Identity\nGo Global'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Already verified? View KYC Status'), findsOneWidget);
    expect(find.text('100% Secure • Safe • AML & GDPR Compliant'), findsOneWidget);
  });

  testWidgets('KycWizardFlowScreen Step 0: Contact and OTP inputs render', (tester) async {
    await tester.pumpWidget(_wrap(const KycWizardFlowScreen(initialStepIndex: 0)));
    await tester.pump();

    expect(find.text('Sign Up & Verification'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('KycWizardFlowScreen Step 1: reCAPTCHA renders and checks', (tester) async {
    await tester.pumpWidget(_wrap(const KycWizardFlowScreen(initialStepIndex: 1)));
    await tester.pump();

    expect(find.text("I'm not a robot"), findsWidgets);

    // Tap the checkbox to verify human
    await tester.tap(find.text("I'm not a robot").last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    // Next should be enabled
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('KycWizardFlowScreen Step 2 & 3: Personal info and document upload render', (tester) async {
    await tester.pumpWidget(_wrap(const KycWizardFlowScreen(key: Key('s2'), initialStepIndex: 2)));
    await tester.pump();

    expect(find.text('Personal Information'), findsWidgets);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('John Smith'), findsNothing);
    expect(find.text('Enter your full legal name'), findsOneWidget);
    expect(find.text('Date of Birth'), findsOneWidget);
    expect(find.text('Nationality'), findsOneWidget);

    await tester.pumpWidget(_wrap(const KycWizardFlowScreen(key: Key('s3'), initialStepIndex: 3)));
    await tester.pump();

    expect(find.text('Document Upload'), findsWidgets);
    expect(find.text('Select Document Type'), findsOneWidget);
    expect(find.text('Upload Front Side'), findsOneWidget);
    expect(find.text('Upload Back Side'), findsOneWidget);
  });

  testWidgets('KycWizardFlowScreen Step 4, 5, 6, 7: Passkey, Face, Review & Status render', (tester) async {
    // Step 4: Passkey
    await tester.pumpWidget(_wrap(const KycWizardFlowScreen(key: Key('s4'), initialStepIndex: 4)));
    await tester.pump();
    expect(find.text('Passkey Verification'), findsWidgets);
    expect(find.text('Verify with Passkey'), findsOneWidget);

    // Step 5: Face Verification
    await tester.pumpWidget(_wrap(const KycWizardFlowScreen(key: Key('s5'), initialStepIndex: 5)));
    await tester.pump();
    expect(find.text('Face Verification'), findsWidgets);
    expect(find.text('Look at the camera'), findsOneWidget);

    // Step 6: Review in Progress
    await tester.pumpWidget(_wrap(const KycWizardFlowScreen(key: Key('s6'), initialStepIndex: 6)));
    await tester.pump();
    expect(find.text('Review in Progress'), findsOneWidget);
    expect(find.text('Identity Document Check'), findsOneWidget);

    // Step 7: KYC Status
    await tester.pumpWidget(_wrap(const KycWizardFlowScreen(key: Key('s7'), initialStepIndex: 7)));
    await tester.pump();
    expect(find.text('Verified'), findsOneWidget);
    expect(find.text('Full KYC'), findsOneWidget);
    expect(find.text('Basic Information'), findsOneWidget);
  });

  testWidgets('KycSettingsScreen and KycHistoryScreen render audit records', (tester) async {
    await tester.pumpWidget(_wrap(const KycSettingsScreen()));
    await tester.pump();

    expect(find.text('KYC Settings'), findsOneWidget);
    expect(find.text('Full KYC Active'), findsOneWidget);
    expect(find.text('Update Personal Information'), findsOneWidget);
    expect(find.text('Passkey Management'), findsOneWidget);
    expect(find.text('KYC History'), findsOneWidget);

    await tester.pumpWidget(_wrap(const KycHistoryScreen()));
    await tester.pump();

    expect(find.text('KYC History'), findsOneWidget);
    expect(find.text('Profile Information'), findsOneWidget);
    expect(find.text('ID Document Verification'), findsOneWidget);
    expect(find.text('Face Verification'), findsOneWidget);
    expect(find.text('Passkey Verification'), findsOneWidget);
  });
}
