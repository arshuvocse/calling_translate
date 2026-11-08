import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/screens/facebook_style_menu_screen.dart';

void main() {
  Widget createTestWidget() {
    final appState = AppState();
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: const MaterialApp(
        home: FacebookStyleMenuScreen(),
      ),
    );
  }

  group('Facebook Style Menu Screen Verification Tests', () {
    testWidgets('Renders Menu header, swap icon, search icon, settings icon, Switch Account and Invite Friends', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Verify Header
      expect(find.text('Menu'), findsOneWidget);
      expect(find.byIcon(Icons.swap_vert_rounded), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.byIcon(Icons.settings_rounded), findsOneWidget);

      // Verify Top Action Cards
      expect(find.text('Switch account'), findsOneWidget);
      expect(find.text('Invite friends'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    });

    testWidgets('Renders all 14 shortcut grid items matching user screenshot exactly', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Check all 14 items inside GridView
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Creator Dashboa...')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Messages')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Groups')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Friends')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Reels')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Marketplace')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Meta AI')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Pages')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Saved')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Memories')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Birthdays')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Events')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Meta Verified')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Feeds')), findsOneWidget);
    });

    testWidgets('Search icon filters menu grid items dynamically', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Tap search icon in header
      await tester.tap(find.byIcon(Icons.search_rounded));
      await tester.pumpAndSettle();

      // Enter search term "Reels"
      await tester.enterText(find.byType(TextField), 'Reels');
      await tester.pumpAndSettle();

      // Verify filtered results in GridView
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Reels')), findsOneWidget);
      expect(find.text('Creator Dashboa...'), findsNothing);
      expect(find.text('Marketplace'), findsNothing);
    });

    testWidgets('Invite Friends card opens invite bottom sheet', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Invite friends'));
      await tester.pumpAndSettle();

      expect(find.text('Invite Friends to SkayHigh'), findsOneWidget);
      expect(find.text('Share Link'), findsOneWidget);
    });

    testWidgets('Switch Account card opens account switcher sheet', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Switch account'));
      await tester.pumpAndSettle();

      expect(find.text('Switch Profile / Account'), findsOneWidget);
      expect(find.text('SkayHigh Business & Deals'), findsOneWidget);
    });

    testWidgets('See more button expands extended power shortcuts including Star Store, Locked Chats and Live', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final seeMoreFinder = find.textContaining('See more');
      expect(seeMoreFinder, findsOneWidget);

      await tester.ensureVisible(seeMoreFinder);
      await tester.tap(seeMoreFinder);
      await tester.pumpAndSettle();

      // Verify newly revealed extended shortcuts
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Live & Talkshows')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Star Store')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Locked Chats')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Orders & Payments')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('Ads & Boost')), findsOneWidget);
      expect(find.descendant(of: find.byType(GridView), matching: find.text('193 Countries')), findsOneWidget);
    });

    testWidgets('Star Store sheet displays official company packages and balance', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Expand see more
      await tester.tap(find.textContaining('See more'));
      await tester.pumpAndSettle();

      // Tap Star Store
      final starStoreFinder = find.descendant(of: find.byType(GridView), matching: find.text('Star Store'));
      await tester.ensureVisible(starStoreFinder);
      await tester.tap(starStoreFinder);
      await tester.pumpAndSettle();

      expect(find.text('SkayHigh Official Star Store'), findsOneWidget);
      expect(find.textContaining('250 ⭐'), findsOneWidget);
      expect(find.text('100 Stars'), findsOneWidget);
      expect(find.text('550 Stars (+50 Bonus)'), findsOneWidget);
    });

    testWidgets('Locked Chats sheet displays WhatsApp-style security vault', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Expand see more
      await tester.tap(find.textContaining('See more'));
      await tester.pumpAndSettle();

      // Tap Locked Chats
      final lockedChatsFinder = find.descendant(of: find.byType(GridView), matching: find.text('Locked Chats'));
      await tester.ensureVisible(lockedChatsFinder);
      await tester.tap(lockedChatsFinder);
      await tester.pumpAndSettle();

      expect(find.textContaining('WhatsApp-Style Locked Chats'), findsOneWidget);
      expect(find.text('Unlock with Biometrics'), findsOneWidget);
    });
  });
}
