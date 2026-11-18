import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/api_client.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/call_screen.dart';
import 'package:voice_translator_app/src/services/global_countries_data.dart';
import 'package:voice_translator_app/src/services/group_conference_service.dart';
import 'package:voice_translator_app/src/services/language_config.dart';
import 'package:voice_translator_app/src/services/webrtc_voice_helper.dart';
import 'package:voice_translator_app/src/widgets/group_call_sheets.dart';
import 'package:voice_translator_app/src/widgets/region_language_selector_dialog.dart';

class _TestInviteGroupConferenceService extends GroupConferenceService {
  final List<AppUser> invitedUsers = [];
  bool nextInviteResult = true;

  _TestInviteGroupConferenceService()
      : super(
          api: ApiClient(),
          token: 'test-token',
          myUserId: '11111111-1111-1111-1111-111111111111',
          myDisplayName: 'Host Babu',
          roomName: 'Global Standup',
          roomIdOrCode: '33333333-3333-3333-3333-333333333333',
          isVideoRoom: true,
        );

  @override
  Future<bool> inviteUserToRoom(AppUser user) async {
    invitedUsers.add(user);
    return nextInviteResult;
  }
}

class _TestContactsAppState extends AppState {
  int loadUsersCallCount = 0;

  @override
  Future<void> loadUsers() async {
    loadUsersCallCount++;
    users = [
      AppUser(
        id: '22222222-2222-2222-2222-222222222222',
        displayName: 'Asad Friend',
        email: 'asad@example.com',
        preferredSourceLanguage: 'bn-BD',
        preferredTargetLanguage: 'en-US',
      ),
    ];
    notifyListeners();
  }
}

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

  test('LanguageConfig.resolve supports all 195 GlobalCountriesData dialects without resetting', () {
    for (final country in GlobalCountriesData.allCountries) {
      final resolved = LanguageConfig.resolve(country.defaultLanguageCode);
      expect(
        resolved.code,
        country.defaultLanguageCode,
        reason: 'Country ${country.name} (${country.defaultLanguageCode}) should resolve without fallback',
      );
    }
  });

  testWidgets('RegionLanguageSelectorDialog search keeps active selections intact while picking target', (tester) async {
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
                      currentSourceLang: 'bn-BD',
                      currentTargetLang: 'en-US',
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

    // Filter by "Saudi Arabia" - Speaking should remain Bangladesh (bn-BD), not jump
    await tester.enterText(find.byType(TextField), 'Saudi Arabia');
    await tester.pumpAndSettle();
    expect(find.textContaining('Bangladesh (BD)'), findsOneWidget);

    await tester.tap(find.text('Save Settings'));
    await tester.pumpAndSettle();

    expect(savedSrc, 'bn-BD');
    expect(savedTgt, 'en-US');
  });

  test('WebRtcVoiceHelper ICE config excludes dead openrelay TURN servers', () {
    final servers = WebRtcVoiceHelper.standardIceConfig['iceServers'] as List;
    final urls = servers.map((s) => (s as Map)['urls'].toString()).toList();
    expect(urls.any((u) => u.contains('openrelay.metered.ca')), isFalse);
    expect(urls.any((u) => u.startsWith('stun:')), isTrue);
  });

  test('parseGroupCallInviteAction decodes structured invites, legacy invite, and ignores non-invites', () {
    final videoInvite = parseGroupCallInviteAction(
      {
        'roomId': '33333333-3333-3333-3333-333333333333',
        'callerUserId': '22222222-2222-2222-2222-222222222222',
        'action':
            'skayhigh_invite:{"roomId":"33333333-3333-3333-3333-333333333333","roomName":"Product Sync","isVideo":true,"callerName":"Asad"}',
      },
      currentUserId: '11111111-1111-1111-1111-111111111111',
    );
    expect(videoInvite, isNotNull);
    expect(videoInvite!.roomId, '33333333-3333-3333-3333-333333333333');
    expect(videoInvite.roomName, 'Product Sync');
    expect(videoInvite.callerName, 'Asad');
    expect(videoInvite.isVideo, isTrue);

    final legacyInvite = parseGroupCallInviteAction(
      {
        'roomId': '44444444-4444-4444-4444-444444444444',
        'callerUserId': '22222222-2222-2222-2222-222222222222',
        'action': 'invite',
      },
      currentUserId: '11111111-1111-1111-1111-111111111111',
    );
    expect(legacyInvite, isNotNull);
    expect(legacyInvite!.isVideo, isFalse);

    final selfInvite = parseGroupCallInviteAction(
      {
        'roomId': '33333333-3333-3333-3333-333333333333',
        'callerUserId': '11111111-1111-1111-1111-111111111111',
        'action': 'invite',
      },
      currentUserId: '11111111-1111-1111-1111-111111111111',
    );
    expect(selfInvite, isNull);

    final confPayload = parseGroupCallInviteAction(
      {
        'roomId': '33333333-3333-3333-3333-333333333333',
        'callerUserId': '22222222-2222-2222-2222-222222222222',
        'action': 'conf_json:{"kind":"caption"}',
      },
      currentUserId: '11111111-1111-1111-1111-111111111111',
    );
    expect(confPayload, isNull);
  });

  testWidgets('showAddParticipantsSheet auto-loads contacts and only marks Invited on success', (tester) async {
    final appState = _TestContactsAppState();
    final conf = _TestInviteGroupConferenceService();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showAddParticipantsSheet(context, conf),
                  child: const Text('Add People'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Add People'));
    await tester.pumpAndSettle();

    expect(appState.loadUsersCallCount, 1);
    expect(find.text('Asad Friend'), findsOneWidget);

    conf.nextInviteResult = false;
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(conf.invitedUsers.length, 1);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Invited'), findsNothing);

    conf.nextInviteResult = true;
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(conf.invitedUsers.length, 2);
    expect(find.text('Invited'), findsOneWidget);
    conf.dispose();
  });

  testWidgets('RegionLanguageSelectorDialog searches by language name and swaps dialects', (tester) async {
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
                      currentSourceLang: 'bn-BD',
                      currentTargetLang: 'en-US',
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

    // Searching by language name ("Arabic") must report matches (> 0), not fall back silently
    await tester.enterText(find.byType(TextField), 'Arabic');
    await tester.pumpAndSettle();
    expect(find.textContaining('Found '), findsOneWidget);

    // Swap speaking & target selections
    await tester.tap(find.text('Swap'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Settings'));
    await tester.pumpAndSettle();

    expect(savedSrc, 'en-US');
    expect(savedTgt, 'bn-BD');
  });

  testWidgets('CallScreen preserves user changed preferredTargetLanguage on outgoing call', (tester) async {
    final state = AppState();
    state.currentUser = AuthUser(
      userId: '11111111-1111-1111-1111-111111111111',
      displayName: 'Caller',
      email: 'caller@example.com',
      token: 'demo-token-qa',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'hi-IN',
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
    expect(find.textContaining('hi-IN'), findsOneWidget);
  });

  testWidgets('CallScreen in-call language sheet changes speaking and target languages live', (tester) async {
    final state = AppState();
    state.currentUser = AuthUser(
      userId: '11111111-1111-1111-1111-111111111111',
      displayName: 'Caller',
      email: 'caller@example.com',
      token: 'demo-token-qa',
      preferredSourceLanguage: 'hi-IN',
      preferredTargetLanguage: 'en-US',
    );
    final remote = AppUser(
      id: '22222222-2222-2222-2222-222222222222',
      displayName: 'Araful',
      email: 'araful@example.com',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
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
    expect(find.text('ORIGINAL (hi-IN)'), findsOneWidget);
    expect(find.text('TRANSLATED VOICE (en-US)'), findsOneWidget);

    // Open in-call language selector sheet
    await tester.tap(find.text(' ➔ '));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Change speaking language
    await tester.ensureVisible(find.text('Hindi (India)'));
    await tester.tap(find.text('Hindi (India)'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'Saudi Arabia');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Arabic (Saudi Arabia)').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Change target language
    await tester.ensureVisible(find.text('English (United States)'));
    await tester.tap(find.text('English (United States)'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'Japan');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Japanese (Japan)').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('ORIGINAL (ar-SA)'), findsOneWidget);
    expect(find.text('TRANSLATED VOICE (ja-JP)'), findsOneWidget);
    expect(state.currentUser?.preferredSourceLanguage, 'ar-SA');
    expect(state.currentUser?.preferredTargetLanguage, 'ja-JP');
  });

  testWidgets('CallScreen incoming preserves local user preferred languages over caller payload', (tester) async {
    final state = AppState();
    state.currentUser = AuthUser(
      userId: '22222222-2222-2222-2222-222222222222',
      displayName: 'Araful',
      email: 'araful@example.com',
      token: 'demo-token-qa',
      preferredSourceLanguage: 'ar-SA',
      preferredTargetLanguage: 'ja-JP',
    );
    final caller = AppUser(
      id: '11111111-1111-1111-1111-111111111111',
      displayName: 'Caller',
      email: 'caller@example.com',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          home: CallScreen.incoming(
            remoteUser: caller,
            incomingCallSessionId: '33333333-3333-3333-3333-333333333333',
            incomingCallerName: 'Caller',
            incomingSourceLanguage: 'en-US',
            incomingTargetLanguage: 'hi-IN',
            isVideo: false,
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byIcon(Icons.call));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ORIGINAL (ar-SA)'), findsOneWidget);
    expect(find.text('TRANSLATED VOICE (ja-JP)'), findsOneWidget);
  });

  testWidgets('RegionLanguageSelectorDialog preserves fr-CA and ta-IN cleanly with soft keyboard open', (tester) async {
    String? savedSrc;
    String? savedTgt;

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                showDialog<void>(
                  context: ctx,
                  builder: (_) => RegionLanguageSelectorDialog(
                    currentSourceLang: 'fr-CA',
                    currentTargetLang: 'ta-IN',
                    onSave: (src, tgt) {
                      savedSrc = src;
                      savedTgt = tgt;
                    },
                  ),
                );
              },
              child: const Text('OpenLang'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OpenLang'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save Settings'));
    await tester.tap(find.text('Save Settings'));
    await tester.pumpAndSettle();

    expect(savedSrc, 'fr-CA');
    expect(savedTgt, 'ta-IN');
  });
}

