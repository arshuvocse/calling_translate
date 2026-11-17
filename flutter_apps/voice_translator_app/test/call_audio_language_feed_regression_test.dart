import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/call_screen.dart';
import 'package:voice_translator_app/src/widgets/region_language_selector_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AppState.updateLanguagesAndRegion preserves avatarUrl and updates language pair', () async {
    final state = AppState();
    state.currentUser = AuthUser(
      userId: '11111111-1111-1111-1111-111111111111',
      displayName: 'Babu',
      email: 'babu@example.com',
      token: 'demo-token-qa',
      avatarUrl: 'https://example.com/avatar.jpg',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
    );

    await state.updateLanguagesAndRegion('ar-SA', 'hi-IN');

    expect(state.currentUser?.preferredSourceLanguage, 'ar-SA');
    expect(state.currentUser?.preferredTargetLanguage, 'hi-IN');
    expect(state.currentUser?.avatarUrl, 'https://example.com/avatar.jpg');
  });

  testWidgets('RegionLanguageSelectorDialog resolves short codes (en, bn) without defaulting to Afghanistan', (tester) async {
    String? savedSrc;
    String? savedTgt;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => RegionLanguageSelectorDialog(
                      currentSourceLang: 'bn',
                      currentTargetLang: 'en',
                      onSave: (s, t) {
                        savedSrc = s;
                        savedTgt = t;
                      },
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Bangladesh (BD)'), findsOneWidget);
    expect(find.textContaining('United States (US)'), findsOneWidget);

    await tester.tap(find.text('Save Settings'));
    await tester.pumpAndSettle();

    expect(savedSrc, 'bn-BD');
    expect(savedTgt, 'en-US');
  });

  testWidgets('CallScreen toggles speaker cleanly without crashing', (tester) async {
    final state = AppState();
    state.currentUser = AuthUser(
      userId: '11111111-1111-1111-1111-111111111111',
      displayName: 'Caller',
      email: 'caller@example.com',
      token: 'demo-token-qa',
    );
    final remote = AppUser(
      id: '22222222-2222-2222-2222-222222222222',
      displayName: 'Receiver',
      email: 'receiver@example.com',
      preferredSourceLanguage: 'en-US',
      preferredTargetLanguage: 'bn-BD',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          home: CallScreen.outgoing(remoteUser: remote, isVideo: false),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
  });
}

