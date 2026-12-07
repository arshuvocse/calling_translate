import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models/boost_models.dart';
import 'package:voice_translator_app/src/screens/boost/boost_analytics_screen.dart';
import 'package:voice_translator_app/src/screens/boost/boost_map_preview_widget.dart';
import 'package:voice_translator_app/src/screens/boost/boost_post_wizard_dialog.dart';
import 'package:voice_translator_app/src/screens/boost/boost_wallet_screen.dart';

void main() {
  group('SkayHigh Boost & Wallet System Verification Tests', () {
    test('Boost Models and Reach Calculations match specifications', () {
      final estimate5 = BoostEstimatesModel(
        budgetUsd: 5.0,
        durationDays: 5,
        approxBdt: 600.0,
        minReach: 2000,
        maxReach: 6000,
        audienceSize: 5000,
        recommendedRadiusKm: 10,
        note: 'Starter 5-day boost',
      );

      expect(estimate5.budgetUsd, 5.0);
      expect(estimate5.durationDays, 5);
      expect(estimate5.minReach, 2000);
      expect(estimate5.maxReach, 6000);
      expect(estimate5.approxBdt, 600.0);

      final estimate10 = BoostEstimatesModel(
        budgetUsd: 10.0,
        durationDays: 5,
        approxBdt: 1200.0,
        minReach: 5000,
        maxReach: 15000,
        audienceSize: 12000,
        recommendedRadiusKm: 10,
        note: 'Growth 5-day boost',
      );

      expect(estimate10.budgetUsd, 10.0);
      expect(estimate10.minReach, 5000);
      expect(estimate10.maxReach, 15000);
    });

    testWidgets('BoostMapPreviewWidget renders map canvas, center pin and radius tag', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BoostMapPreviewWidget(
              location: 'Dhaka, Bangladesh',
              radiusKm: 10,
              height: 200,
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(BoostMapPreviewWidget), findsOneWidget);
      expect(find.text('Dhaka, Bangladesh'), findsOneWidget);
      expect(find.text('10 km radius'), findsOneWidget);
      expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
    });

    testWidgets('BoostPostWizardDialog renders budget selection step correctly', (tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: Scaffold(
              body: BoostPostWizardDialog(
                postId: 'post-test-123',
                authorName: 'Travel World',
                postContent: 'Beautiful place in Dubai #Travel',
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Boost Post'), findsOneWidget);
      expect(find.text('Choose Budget'), findsOneWidget);
      expect(find.text(r'$5'), findsOneWidget);
      expect(find.text(r'$10'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      // Advance to Step 2: Target Audience
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Target Audience'), findsOneWidget);
      expect(find.text('Location'), findsOneWidget);
      expect(find.text('Radius'), findsOneWidget);
      expect(find.text('Audience'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Men'), findsOneWidget);
      expect(find.text('Women'), findsOneWidget);

      // Advance to Step 3: Review & Pay
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Review & Pay'), findsOneWidget);
      expect(find.text('Post Preview'), findsOneWidget);
      expect(find.text('Add Funds to Wallet'), findsOneWidget);
      expect(find.text('Add Money & Pay'), findsOneWidget);

      // Advance to Step 4: Add Money / Payment Options
      await tester.tap(find.text('Add Money & Pay'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Choose Payment Method'), findsOneWidget);
      expect(find.text('Credit / Debit Card'), findsOneWidget);
      expect(find.text('PayPal'), findsOneWidget);
      expect(find.text('Apple Pay'), findsOneWidget);
    });

    testWidgets('BoostWalletScreen renders SkayHigh Balance and actions', (tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: BoostWalletScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Wallet'), findsOneWidget);
      expect(find.text('SkayHigh Balance'), findsOneWidget);
      expect(find.text(r'$0.00'), findsAtLeastNWidgets(1));
      expect(find.text('Add Money'), findsOneWidget);
      expect(find.text('Withdraw'), findsOneWidget);
      expect(find.text('Recent Transactions'), findsOneWidget);
    });

    testWidgets('BoostAnalyticsScreen renders 6 key metrics and algorithm workflow', (tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: appState,
          child: const MaterialApp(
            home: BoostAnalyticsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Ad Performance Metrics'), findsNWidgets(2));
      expect(find.text('Reach'), findsOneWidget);
      expect(find.text('Impressions'), findsOneWidget);
      expect(find.text('Engagement'), findsOneWidget);
      expect(find.text('Clicks'), findsOneWidget);
      expect(find.text('CTR'), findsOneWidget);
      expect(find.text('Cost per Result'), findsOneWidget);
      expect(find.text('How the System Works (Algorithm)'), findsOneWidget);
      expect(find.text('Analyze Post Quality'), findsOneWidget);
      expect(find.text('Match with Audience'), findsOneWidget);
    });
  });
}
