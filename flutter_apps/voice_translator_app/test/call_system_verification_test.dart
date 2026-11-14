import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/call_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testUser = AppUser(
    id: 'ce2fbf55-966c-4929-8051-4a183e860d00',
    displayName: 'Test User',
    email: 'test@example.com',
    preferredSourceLanguage: 'bn-BD',
    preferredTargetLanguage: 'en-US',
  );

  final remoteUser = AppUser(
    id: 'dfd338ea-5bdf-4784-89ae-9e84a14658d4',
    displayName: 'Callee Babu',
    email: 'callee@example.com',
    preferredSourceLanguage: 'en-US',
    preferredTargetLanguage: 'bn-BD',
  );

  Widget createTestWidget(Widget child) {
    final appState = AppState();
    appState.currentUser = AuthUser(
      userId: testUser.id,
      displayName: testUser.displayName,
      email: testUser.email,
      token: 'mock-jwt-token',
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

  group('Call System Verification Tests', () {
    testWidgets('1. Outgoing Call starts in ringing/connecting and does NOT auto-connect after 4 seconds', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          CallScreen.outgoing(
            remoteUser: remoteUser,
            isVideo: false,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(CallScreen), findsOneWidget);
      expect(find.text('Callee Babu'), findsWidgets);

      // Verify status is connecting, ringing, or ready (never immediately live without callee response)
      expect(find.textContaining('Live •'), findsNothing);

      // Advance by 4 seconds (previously the fake simulation timer forced it to LIVE at 3.5s)
      await tester.pump(const Duration(seconds: 4));

      // It must NOT be Live because the callee did not accept
      expect(find.textContaining('Live •'), findsNothing);
    });

    testWidgets('2. Incoming Call renders full-screen incoming view with Accept and Decline buttons', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          CallScreen.incoming(
            remoteUser: remoteUser,
            incomingCallSessionId: '49f0547e-e42e-47ce-8882-56df8252ad45',
            incomingCallerName: 'Callee Babu',
            incomingSourceLanguage: 'en-US',
            incomingTargetLanguage: 'bn-BD',
            isVideo: false,
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Incoming Voice Call'), findsOneWidget);
      expect(find.text('Callee Babu'), findsWidgets);
      expect(find.text('Accept'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);
    });

    testWidgets('3. Incoming Video Call reflects Video mode correctly', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          CallScreen.incoming(
            remoteUser: remoteUser,
            incomingCallSessionId: '6e568c2c-3082-4034-9135-45b5a5ee9400',
            incomingCallerName: 'Callee Babu',
            incomingSourceLanguage: 'en-US',
            incomingTargetLanguage: 'bn-BD',
            isVideo: true,
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Incoming Video Call'), findsOneWidget);
      expect(find.byIcon(Icons.videocam), findsWidgets);
    });
  });
}
