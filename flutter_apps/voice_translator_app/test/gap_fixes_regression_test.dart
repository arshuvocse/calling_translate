import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/admin_dashboard_screen.dart';
import 'package:voice_translator_app/src/screens/community/community_announcements_screen.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_models.dart';
import 'package:voice_translator_app/src/widgets/real_video_player_surface.dart';

void main() {
  test('Financial and KYC models default to neutral zero/empty values instead of hardcoded mocks', () {
    final wallet = ExchangeWalletModel.fromJson({});
    expect(wallet.totalBalance, 0.0);
    expect(wallet.availableBalance, 0.0);
    expect(wallet.pendingBalance, 0.0);
    expect(wallet.rewardBalance, 0.0);
    expect(wallet.lifetimeEarnings, 0.0);
    expect(wallet.exchangeId, '');

    final agent = ExchangeAgentModel.fromJson({});
    expect(agent.agentCode, '');
    expect(agent.displayName, '');
    expect(agent.rating, 0.0);
    expect(agent.availableLiquidityBdt, 0.0);
    expect(agent.pricePerUsdtBdt, 0.0);

    final fee = FeePreviewModel.fromJson({});
    expect(fee.ratePerUsd, 0.0);
    expect(fee.netPayoutBdt, 0.0);

    final adminDash = AdminExchangeDashboardModel.fromJson({});
    expect(adminDash.totalVolumeUsd, 0.0);
    expect(adminDash.totalFeesEarnedBdt, 0.0);
    expect(adminDash.totalTransactions, 0);

    final kyc = KycStatusModel.fromJson({});
    expect(kyc.fullName, '');
    expect(kyc.email, '');
    expect(kyc.hasPasskey, isFalse);
    expect(kyc.phoneVerified, isFalse);
    expect(kyc.emailVerified, isFalse);
    expect(kyc.isHumanVerified, isFalse);
  });

  testWidgets('AdminDashboardScreen requires admin auth instead of showing fake mock metrics', (tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Admin authentication required'), findsOneWidget);
    expect(find.text('1,284'), findsNothing);
    expect(find.text('Inappropriate voice message in public room'), findsNothing);
  });

  testWidgets('RealVideoPlayerSurface renders cleanly with empty URL fallback', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 200,
            child: RealVideoPlayerSurface(
              videoUrl: '',
              thumbnailUrl: '',
              isPlaying: true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.play_circle_outline_rounded), findsOneWidget);
  });

  testWidgets('CommunityAnnouncementsScreen post modal exposes image URL input and closes cleanly', (tester) async {
    final appState = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: const MaterialApp(
          home: CommunityAnnouncementsScreen(communityId: 'comm-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Post Announcement'));
    await tester.pumpAndSettle();

    expect(find.text('Post Announcement'), findsOneWidget);
    expect(find.text('Image URL (Optional)'), findsOneWidget);

    Navigator.of(tester.element(find.text('Post Announcement'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Post Announcement'), findsNothing);
  });
}
