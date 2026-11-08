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
    testWidgets('Renders Menu header, swap icon, search icon, Switch Account and Invite Friends', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Verify Header
      expect(find.text('Menu'), findsOneWidget);
      expect(find.byIcon(Icons.swap_vert_rounded), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);

      // Verify Top Action Cards
      expect(find.text('Switch account'), findsOneWidget);
      expect(find.text('Invite friends'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    });

    testWidgets('Renders all 14 shortcut grid items matching user screenshot exactly', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Check all 14 items
      expect(find.text('Creator Dashboa...'), findsOneWidget);
      expect(find.text('Messages'), findsOneWidget);
      expect(find.text('Groups'), findsOneWidget);
      expect(find.text('Friends'), findsOneWidget);
      expect(find.text('Reels'), findsOneWidget);
      expect(find.text('Marketplace'), findsOneWidget);
      expect(find.text('Meta AI'), findsOneWidget);
      expect(find.text('Pages'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);
      expect(find.text('Memories'), findsOneWidget);
      expect(find.text('Birthdays'), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);
      expect(find.text('Meta Verified'), findsOneWidget);
      expect(find.text('Feeds'), findsOneWidget);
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
      expect(find.text('Log into another account'), findsOneWidget);
    });
  });
}
