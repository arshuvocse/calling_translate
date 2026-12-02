import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/screens/app_settings_screen.dart';
import 'package:voice_translator_app/src/screens/main_shell_screen.dart';
import 'package:voice_translator_app/src/screens/video_feed_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AppState themeMode persists and AppSettingsScreen toggles Light/Dark', (tester) async {
    final appState = AppState();
    await appState.restoreSession();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: MaterialApp(
          themeMode: appState.themeMode,
          home: const AppSettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(appState.themeMode, ThemeMode.system);
    expect(find.text('Appearance'), findsOneWidget);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(appState.themeMode, ThemeMode.light);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(appState.themeMode, ThemeMode.dark);
  });

  testWidgets('MainShellScreen adapts between mobile BottomAppBar and desktop NavigationRail', (tester) async {
    final appState = AppState();
    await appState.restoreSession();

    // 1. Mobile viewport (390x844) -> BottomAppBar
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(home: MainShellScreen()),
      ),
    );
    await tester.pump();
    expect(find.byType(BottomAppBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    // 2. Desktop Web viewport (1280x800) -> NavigationRail
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BottomAppBar), findsNothing);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('VideoPlayerScreen displays dynamic duration, real description, and interactive playback toggle', (tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(
          home: VideoPlayerScreen(
            video: {
              'id': 'vid-real-1',
              'title': 'Live Architecture Review',
              'description': 'Detailed walkthrough of real-time speech pipeline.',
              'author': 'SkayHigh Engineering',
              'duration': '12:40',
              'views': '1.2K views',
              'category': 'Tech',
              'thumbnail': '',
            },
          ),
        ),
      ),
    );
    await tester.pump();

    // Verify hardcoded mockup strings are gone and real values render
    expect(find.text('05:30'), findsNothing);
    expect(find.text('24:35'), findsNothing);
    expect(find.textContaining('Join me as I explore'), findsNothing);
    expect(find.text('12:40'), findsOneWidget);
    expect(find.text('Detailed walkthrough of real-time speech pipeline.'), findsOneWidget);

    // Toggle play/pause state (starts playing -> pauses -> plays)
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
  });
}
