import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models/creator_dashboard_models.dart';
import 'package:voice_translator_app/src/screens/creator_dashboard_screen.dart';

void main() {
  Widget createTestWidget({
    int initialCategoryIndex = 0,
    int initialInsightsSubTabIndex = 0,
  }) {
    final appState = AppState();
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: MaterialApp(
        home: CreatorDashboardScreen(
          initialCategoryIndex: initialCategoryIndex,
          initialInsightsSubTabIndex: initialInsightsSubTabIndex,
        ),
      ),
    );
  }

  group('SkayHigh Creator Dashboard Screen Tests', () {
    testWidgets('Renders all core header, category tabs, sub-tabs, Time Spent, Stars, Live, Gifts, and banner', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Header
      expect(find.text('SkayHigh'), findsOneWidget);
      expect(find.text('Creator Dashboard'), findsOneWidget);

      // Top Category Tabs
      expect(find.text('Insights'), findsOneWidget);
      expect(find.text('Content'), findsOneWidget);
      expect(find.text('Engagement'), findsOneWidget);
      expect(find.text('Monetization'), findsOneWidget);

      // Insights Sub-tabs
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('Stars'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(find.text('Gifts'), findsOneWidget);

      // Time Spent Hero Card
      expect(find.text('Time Spent'), findsOneWidget);
      expect(find.text('Your SkayHigh usage time'), findsOneWidget);
      expect(find.text('58h 45m'), findsWidgets);
      expect(find.text('Daily Average'), findsOneWidget);
      expect(find.text('2h 05m'), findsOneWidget);

      // 4 Mini Stat Cards
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('2h 35m'), findsOneWidget);
      expect(find.text('This Week'), findsOneWidget);
      expect(find.text('14h 20m'), findsOneWidget);
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('Total Usage'), findsOneWidget);
      expect(find.text('412h 18m'), findsOneWidget);

      // Stars Dashboard
      expect(find.text('Stars Dashboard'), findsOneWidget);
      expect(find.text('12,850'), findsOneWidget);
      expect(find.text('Live Stars'), findsOneWidget);
      expect(find.text('9,500'), findsOneWidget);
      expect(find.text('Comment Stars'), findsOneWidget);
      expect(find.text('3,350'), findsOneWidget);
      expect(find.text('Silver'), findsOneWidget);

      // Live Summary & Gifts Received
      expect(find.text('Live Summary'), findsOneWidget);
      expect(find.text('42h 30m'), findsOneWidget);
      expect(find.text('Gifts Received'), findsOneWidget);
      expect(find.text('8,650'), findsOneWidget);

      // Motivational Footer
      expect(find.text('Keep Creating Amazing Content!'), findsOneWidget);
      expect(find.text('View Tips →'), findsOneWidget);
    });

    testWidgets('Switches across Insights sub-tabs (Stars, Live, Gifts) and top categories (Content, Engagement, Monetization)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Switch to Stars sub-tab
      await tester.tap(find.text('Stars'));
      await tester.pumpAndSettle();
      expect(find.text('Creator Star Milestones'), findsOneWidget);
      expect(find.text('Recent Star Activity'), findsOneWidget);

      // Switch to Live sub-tab
      await tester.tap(find.text('Live'));
      await tester.pumpAndSettle();
      expect(find.text('Live Broadcast Analytics'), findsOneWidget);
      expect(find.text('Go Live'), findsOneWidget);

      // Switch to Gifts sub-tab
      await tester.tap(find.text('Gifts'));
      await tester.pumpAndSettle();
      expect(find.text('Gifts Received Summary'), findsOneWidget);
      expect(find.text('Top Gift Breakdown'), findsOneWidget);

      // Switch top category to Content
      await tester.tap(find.text('Content'));
      await tester.pumpAndSettle();
      expect(find.text('Content Performance'), findsOneWidget);
      expect(find.text('Top Performing Videos'), findsOneWidget);

      // Switch top category to Engagement
      await tester.tap(find.text('Engagement'));
      await tester.pumpAndSettle();
      expect(find.text('Audience Engagement'), findsOneWidget);
      expect(find.text('CreatorHub Country & Global Rankings'), findsOneWidget);

      // Switch top category to Monetization
      final monetizationFinder = find.text('Monetization');
      await tester.ensureVisible(monetizationFinder);
      await tester.pumpAndSettle();
      await tester.tap(monetizationFinder);
      await tester.pumpAndSettle();
      expect(find.text('Total Estimated Revenue'), findsOneWidget);
      expect(find.text('Wallet & Withdraw Earnings'), findsOneWidget);
    });

    testWidgets('View Tips button opens SkayHigh Creator Growth Tips sheet', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      final tipsBtn = find.text('View Tips →');
      await tester.tap(tipsBtn);
      await tester.pumpAndSettle();

      expect(find.text('SkayHigh Creator Growth Tips'), findsOneWidget);
      expect(find.text('Enable Multi-Language Live Subtitles'), findsOneWidget);
    });

    test('SkayHighCreatorDashboardModel.fromJson parses full API payload accurately', () {
      final json = <String, dynamic>{
        'timeframe': '28d',
        'starsTimeframe': '28d',
        'unreadNotificationsCount': 4,
        'motivationalTitle': 'Keep Creating!',
        'motivationalSubtitle': 'Growing fast',
        'timeSpent': {
          'totalMinutes': 3525,
          'formattedTotal': '58h 45m',
          'growthPercent': 12,
          'dailyAverageMinutes': 125,
          'formattedDailyAverage': '2h 05m',
          'todayMinutes': 155,
          'todayGrowthPercent': 18,
          'weekMinutes': 860,
          'weekGrowthPercent': 21,
          'monthMinutes': 3525,
          'monthGrowthPercent': 12,
          'totalUsageMinutes': 24738,
          'formattedTotalUsage': '412h 18m',
          'dailyBars': [
            {
              'dateLabel': 'Nov 03',
              'isoDate': '2026-11-03',
              'minutes': 200,
              'formattedDuration': '3h 20m',
              'isPeak': true,
            }
          ],
        },
        'stars': {
          'totalStars': 12850,
          'growthPercent': 40,
          'estimatedUsd': 64.25,
          'liveStars': 9500,
          'commentStars': 3350,
          'giftStars': 0,
          'levelName': 'Silver',
          'levelCurrentProgress': 1250,
          'levelTarget': 1500,
        },
        'liveSummary': {
          'totalLiveMinutes': 2550,
          'formattedTotalLiveTime': '42h 30m',
          'totalLives': 12,
          'todayLiveMinutes': 80,
          'formattedTodayLiveTime': '1h 20m',
          'peakViewers': 1420,
          'totalLiveLikes': 900,
        },
        'giftsReceived': {
          'totalGifts': 8650,
          'estimatedEarningsUsd': 43.25,
        },
        'content': {
          'totalViews': 150000,
          'totalLikes': 4200,
          'totalComments': 300,
          'totalShares': 90,
          'totalVideos': 15,
          'totalShorts': 10,
          'subscribers': 5000,
          'followers': 3200,
          'averageWatchDurationSeconds': 41.2,
        },
        'monetization': {
          'totalEstimatedEarningsUsd': 107.50,
          'availableWalletUsd': 0.0,
          'starsEarningsUsd': 64.25,
          'giftsEarningsUsd': 43.25,
        },
      };

      final model = SkayHighCreatorDashboardModel.fromJson(json);
      expect(model.unreadNotificationsCount, 4);
      expect(model.timeSpent.formattedTotal, '58h 45m');
      expect(model.timeSpent.dailyBars.single.isPeak, isTrue);
      expect(model.stars.totalStars, 12850);
      expect(model.stars.estimatedUsd, 64.25);
      expect(model.liveSummary.totalLives, 12);
      expect(model.giftsReceived.totalGifts, 8650);
      expect(model.monetization.totalEstimatedEarningsUsd, 107.50);
    });
  });
}
