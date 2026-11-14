import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/active_rooms_screen.dart';
import 'package:voice_translator_app/src/screens/admin_dashboard_screen.dart';
import 'package:voice_translator_app/src/screens/all_settings_detailed_screen.dart';
import 'package:voice_translator_app/src/screens/app_settings_screen.dart';
import 'package:voice_translator_app/src/screens/auth_screen.dart';
import 'package:voice_translator_app/src/screens/boost/boost_analytics_screen.dart';
import 'package:voice_translator_app/src/screens/boost/boost_wallet_screen.dart';
import 'package:voice_translator_app/src/screens/call_screen.dart';
import 'package:voice_translator_app/src/screens/channel_profile_screen.dart';
import 'package:voice_translator_app/src/screens/chat_screen.dart';
import 'package:voice_translator_app/src/screens/community/community_announcements_screen.dart';
import 'package:voice_translator_app/src/screens/community/community_home_screen.dart';
import 'package:voice_translator_app/src/screens/community/community_list_screen.dart';
import 'package:voice_translator_app/src/screens/community/create_community_wizard_screen.dart';
import 'package:voice_translator_app/src/screens/create_unified_post_screen.dart';
import 'package:voice_translator_app/src/screens/creator_analytics_screen.dart';
import 'package:voice_translator_app/src/screens/creator_hub_screen.dart';
import 'package:voice_translator_app/src/screens/deals/secure_deal_shell_screen.dart';
import 'package:voice_translator_app/src/screens/exchange/admin_exchange_dashboard_screen.dart';
import 'package:voice_translator_app/src/screens/exchange/agent_identity_screen.dart';
import 'package:voice_translator_app/src/screens/exchange/creator_escrow_flow_screen.dart';
import 'package:voice_translator_app/src/screens/exchange/exchange_identity_screen.dart';
import 'package:voice_translator_app/src/screens/exchange/p2p_trading_market_screen.dart';
import 'package:voice_translator_app/src/screens/facebook_style_menu_screen.dart';
import 'package:voice_translator_app/src/screens/friends_screen.dart';
import 'package:voice_translator_app/src/screens/galaxy_home_screen.dart';
import 'package:voice_translator_app/src/screens/global_search_screen.dart';
import 'package:voice_translator_app/src/screens/groups_screen.dart';
import 'package:voice_translator_app/src/screens/hd_camera_screen.dart';
import 'package:voice_translator_app/src/screens/home_feed_screen.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_history_screen.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_intro_landing_screen.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_settings_screen.dart';
import 'package:voice_translator_app/src/screens/kyc/kyc_wizard_flow_screen.dart';
import 'package:voice_translator_app/src/screens/live_ai_voice_translator_screen.dart';
import 'package:voice_translator_app/src/screens/live_hub_screen.dart';
import 'package:voice_translator_app/src/screens/live_stream_broadcast_screen.dart';
import 'package:voice_translator_app/src/screens/live_stream_viewer_screen.dart';
import 'package:voice_translator_app/src/screens/main_shell_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_buy_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_categories_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_create_listing_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_home_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_profile_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_shell_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_chat_list_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_connect_shell_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_home_dashboard_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_map_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_nearby_radar_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_profile_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_sos_screen.dart';
import 'package:voice_translator_app/src/screens/nexora_universe_screen.dart';
import 'package:voice_translator_app/src/screens/notifications_screen.dart';
import 'package:voice_translator_app/src/screens/pages_screen.dart';
import 'package:voice_translator_app/src/screens/saved_content_screen.dart';
import 'package:voice_translator_app/src/screens/settings/account_security_screen.dart';
import 'package:voice_translator_app/src/screens/settings/activity_log_screen.dart';
import 'package:voice_translator_app/src/screens/settings/blocked_users_screen.dart';
import 'package:voice_translator_app/src/screens/settings/data_storage_screen.dart';
import 'package:voice_translator_app/src/screens/settings/deactivate_delete_screen.dart';
import 'package:voice_translator_app/src/screens/settings/followers_following_screen.dart';
import 'package:voice_translator_app/src/screens/settings/help_support_screen.dart';
import 'package:voice_translator_app/src/screens/settings/notification_settings_screen.dart';
import 'package:voice_translator_app/src/screens/settings/post_reach_screen.dart';
import 'package:voice_translator_app/src/screens/settings/privacy_settings_screen.dart';
import 'package:voice_translator_app/src/screens/settings/security_audit_dashboard_screen.dart';
import 'package:voice_translator_app/src/screens/shorts_feed_screen.dart';
import 'package:voice_translator_app/src/screens/signal_chat_list_screen.dart';
import 'package:voice_translator_app/src/screens/space_details_screen.dart';
import 'package:voice_translator_app/src/screens/story_editor_screen.dart';
import 'package:voice_translator_app/src/screens/story_viewer_screen.dart';
import 'package:voice_translator_app/src/screens/upload_create_video_screen.dart';
import 'package:voice_translator_app/src/screens/user_list_screen.dart';
import 'package:voice_translator_app/src/screens/user_profile_screen.dart';
import 'package:voice_translator_app/src/screens/video_feed_screen.dart';
import 'package:voice_translator_app/src/screens/video_room_screen.dart';
import 'package:voice_translator_app/src/screens/video_search_series_screen.dart';
import 'package:voice_translator_app/src/screens/voice_room_screen.dart';
import 'package:voice_translator_app/src/screens/wallet_income_screen.dart';
import 'package:voice_translator_app/src/models/user_profile_details.dart';
import 'package:voice_translator_app/src/models/community_models.dart';
import 'package:voice_translator_app/src/screens/boost/boost_map_preview_widget.dart';
import 'package:voice_translator_app/src/screens/boost/boost_post_wizard_dialog.dart';
import 'package:voice_translator_app/src/screens/community/community_members_screen.dart';
import 'package:voice_translator_app/src/screens/community/community_settings_screen.dart';
import 'package:voice_translator_app/src/screens/create_composer_modal.dart';
import 'package:voice_translator_app/src/screens/exchange/p2p_agent_profile_screen.dart';
import 'package:voice_translator_app/src/screens/full_video_player_screen.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_models.dart';
import 'package:voice_translator_app/src/screens/marketplace/marketplace_product_detail_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_conversation_screen.dart';
import 'package:voice_translator_app/src/screens/mesh/mesh_onboarding_modal.dart';
import 'package:voice_translator_app/src/screens/profile/about_me_bottom_sheet.dart';
import 'package:voice_translator_app/src/screens/profile/contact_basic_info_screen.dart';
import 'package:voice_translator_app/src/screens/profile/detailed_about_screen.dart';
import 'package:voice_translator_app/src/screens/profile/edit_profile_screen.dart';
import 'package:voice_translator_app/src/screens/profile/social_links_screen.dart';
import 'package:voice_translator_app/src/screens/video_notifications_sheet.dart';

class _MockSmokeHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockSmokeRequest(url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) async => _MockSmokeRequest(url);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async => _MockSmokeRequest(url);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockSmokeHeaders implements HttpHeaders {
  final Map<String, List<String>> _headers = {'content-type': ['application/json; charset=utf-8']};
  @override
  void forEach(void Function(String name, List<String> values) action) => _headers.forEach(action);
  @override
  List<String>? operator [](String name) => _headers[name.toLowerCase()];
  @override
  String? value(String name) => _headers[name.toLowerCase()]?.first;
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _headers.putIfAbsent(name.toLowerCase(), () => []).add(value.toString());
  }
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _headers[name.toLowerCase()] = [value.toString()];
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockSmokeRequest implements HttpClientRequest {
  final Uri? url;
  _MockSmokeRequest([this.url]);
  @override
  final HttpHeaders headers = _MockSmokeHeaders();
  @override
  void add(List<int> data) {}
  @override
  void write(Object? obj) {}
  @override
  Future addStream(Stream<List<int>> stream) async {}
  @override
  Future<HttpClientResponse> close() async {
    final path = url?.path.toLowerCase() ?? '';
    final host = url?.host.toLowerCase() ?? '';
    if (path.endsWith('.png') || path.endsWith('.jpg') || path.endsWith('.jpeg') || host.contains('pravatar') || host.contains('unsplash')) {
      return _MockSmokeResponse(_MockSmokeResponse._transparentImage);
    }
    if (path.contains('negotiate')) {
      return _MockSmokeResponse('{"connectionId":"mock-conn","negotiateVersion":1,"availableTransports":[]}'.codeUnits);
    }
    return _MockSmokeResponse('[]'.codeUnits);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockSmokeResponse implements HttpClientResponse {
  final List<int> _bytes;
  @override
  final HttpHeaders headers = _MockSmokeHeaders();
  _MockSmokeResponse([List<int>? bytes]) : _bytes = bytes ?? _transparentImage;

  static final _transparentImage = [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ];

  @override
  int get statusCode => 200;
  @override
  String get reasonPhrase => 'OK';
  @override
  bool get isRedirect => false;
  @override
  bool get persistentConnection => false;
  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];
  @override
  int get contentLength => _bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
      {Function? onError, void Function()? onDone, bool? cancelOnError}) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(onData,
        onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _SmokeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockSmokeHttpClient();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _SmokeHttpOverrides();

  late AppState appState;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    appState = AppState();
    await appState.loginAsDemo();
  });

  Widget wrapWithScaffold(Widget child) {
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: MaterialApp(
        home: Scaffold(
          body: Material(
            child: child,
          ),
        ),
      ),
    );
  }

  Future<void> testScreen(WidgetTester tester, Widget screen, Type type) async {
    await tester.pumpWidget(wrapWithScaffold(screen));
    await tester.pump();
    expect(find.byType(type), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
  }

  group('Full Project A-to-Z Screen Verification (Zero Missing Pages)', () {
    testWidgets('1. Auth & Core Shell Screens', (tester) async {
      await testScreen(tester, const AuthScreen(), AuthScreen);
      await testScreen(tester, const HomeFeedScreen(), HomeFeedScreen);
      await testScreen(tester, const GlobalSearchScreen(), GlobalSearchScreen);
      await testScreen(tester, const MainShellScreen(), MainShellScreen);
      await testScreen(tester, const UserListScreen(), UserListScreen);
    });

    testWidgets('2. Voice, Video & Live AI Translation Screens', (tester) async {
      final dummyUser = AppUser.fromJson({
        'id': 'u2',
        'displayName': 'Nusrat Jahan',
        'email': 'nusrat@test.com',
      });

      await testScreen(tester, const LiveAiVoiceTranslatorScreen(), LiveAiVoiceTranslatorScreen);
      await testScreen(tester, CallScreen.outgoing(remoteUser: dummyUser, isVideo: true), CallScreen);
      await testScreen(tester, const VoiceRoomScreen(), VoiceRoomScreen);
      await testScreen(tester, const VideoRoomScreen(), VideoRoomScreen);
      await testScreen(tester, const ActiveRoomsScreen(), ActiveRoomsScreen);
      await testScreen(tester, const SpaceDetailsScreen(), SpaceDetailsScreen);
    });

    testWidgets('3. Facebook-Style Live Broadcast & Gift Hub', (tester) async {
      final dummyStream = LiveStreamModel.fromJson({
        'id': 's1',
        'title': 'Test Live Stream',
        'hostUserId': 'u1',
        'hostName': 'Test Host',
      });

      await testScreen(tester, const LiveHubScreen(), LiveHubScreen);
      await testScreen(tester, const LiveStreamBroadcastScreen(title: 'Live Stream QA'), LiveStreamBroadcastScreen);
      await testScreen(tester, LiveStreamViewerScreen(liveStream: dummyStream), LiveStreamViewerScreen);
    });

    testWidgets('4. Signal Chat & Story Media System', (tester) async {
      final dummyUser = AppUser.fromJson({
        'id': 'u2',
        'displayName': 'Nusrat Jahan',
        'email': 'nusrat@test.com',
      });
      await testScreen(tester, ChatScreen(remoteUser: dummyUser), ChatScreen);
      await testScreen(tester, const SignalChatListScreen(), SignalChatListScreen);
      await testScreen(tester, const StoryViewerScreen(), StoryViewerScreen);
      await testScreen(tester, const StoryEditorScreen(), StoryEditorScreen);
    });

    testWidgets('5. Social, Groups, Pages & Discovery', (tester) async {
      await testScreen(tester, const FacebookStyleMenuScreen(), FacebookStyleMenuScreen);
      await testScreen(tester, const FriendsScreen(), FriendsScreen);
      await testScreen(tester, const GroupsScreen(), GroupsScreen);
      await testScreen(tester, const PagesScreen(), PagesScreen);
      await testScreen(tester, const SavedContentScreen(), SavedContentScreen);
      await testScreen(tester, const NotificationsScreen(), NotificationsScreen);
      await testScreen(tester, const NexoraUniverseScreen(), NexoraUniverseScreen);
      await testScreen(tester, const GalaxyHomeScreen(), GalaxyHomeScreen);
    });

    testWidgets('6. SecureDeal Escrow & P2P Exchange System', (tester) async {
      await testScreen(tester, const SecureDealShellScreen(), SecureDealShellScreen);
      await testScreen(tester, const AdminExchangeDashboardScreen(), AdminExchangeDashboardScreen);
      await testScreen(tester, const AgentIdentityScreen(), AgentIdentityScreen);
      await testScreen(tester, const CreatorEscrowFlowScreen(), CreatorEscrowFlowScreen);
      await testScreen(tester, const ExchangeIdentityScreen(), ExchangeIdentityScreen);
      await testScreen(tester, const P2pTradingMarketScreen(), P2pTradingMarketScreen);
      await testScreen(
        tester,
        const P2pAgentProfileScreen(
          agentCode: 'AG-01',
          agentName: 'Rahim Cash',
          rating: '4.9',
          trades: '1,420',
          sellPrice: '118.5',
          buyPrice: '116.2',
          limit: '1,000 - 50,000 BDT',
          availableUsdt: '2,500 USDT',
        ),
        P2pAgentProfileScreen,
      );
      await testScreen(tester, const WalletIncomeScreen(), WalletIncomeScreen);
    });

    testWidgets('7. Community Groups System (10-15 Infographic Groups)', (tester) async {
      final dummyCommunity = CommunityDetailModel.fromJson({
        'id': 'c1',
        'name': 'Tech Pioneers',
        'groupLimit': 12,
        'currentGroupsCount': 5,
        'adminsCount': 2,
        'totalMembersCount': 120,
        'creatorName': 'Arshu',
        'isMember': true,
        'userRole': 'Creator',
        'createdAt': '2026-01-01T00:00:00Z',
      });

      await testScreen(tester, const CommunityListScreen(), CommunityListScreen);
      await testScreen(tester, const CommunityHomeScreen(communityId: 'c1'), CommunityHomeScreen);
      await testScreen(tester, const CommunityAnnouncementsScreen(communityId: 'c1'), CommunityAnnouncementsScreen);
      await testScreen(tester, const CommunityMembersScreen(communityId: 'c1'), CommunityMembersScreen);
      await testScreen(tester, CommunitySettingsScreen(community: dummyCommunity), CommunitySettingsScreen);
      await testScreen(tester, const CreateCommunityWizardScreen(), CreateCommunityWizardScreen);
    });

    testWidgets('8. Offline Bluetooth MeshConnect System', (tester) async {
      await testScreen(tester, const MeshConnectShellScreen(), MeshConnectShellScreen);
      await testScreen(tester, const MeshHomeDashboardScreen(), MeshHomeDashboardScreen);
      await testScreen(tester, const MeshNearbyRadarScreen(), MeshNearbyRadarScreen);
      await testScreen(tester, const MeshChatListScreen(), MeshChatListScreen);
      await testScreen(
        tester,
        const MeshConversationScreen(
          conversationId: 'conv1',
          title: 'Peer Mesh',
          peerDistance: '12m',
        ),
        MeshConversationScreen,
      );
      await testScreen(tester, const MeshMapScreen(), MeshMapScreen);
      await testScreen(tester, const MeshSosScreen(), MeshSosScreen);
      await testScreen(tester, MeshOnboardingModal(onDismiss: () {}), MeshOnboardingModal);
      await testScreen(tester, const MeshProfileScreen(), MeshProfileScreen);
    });

    testWidgets('9. International KYC Verification System', (tester) async {
      await testScreen(tester, const KycIntroLandingScreen(), KycIntroLandingScreen);
      await testScreen(tester, const KycWizardFlowScreen(), KycWizardFlowScreen);
      await testScreen(tester, const KycSettingsScreen(), KycSettingsScreen);
      await testScreen(tester, const KycHistoryScreen(), KycHistoryScreen);
    });

    testWidgets('10. Marketplace Buy & Sell System', (tester) async {
      final dummyProduct = MarketListingModel(
        id: 'p1',
        title: 'iPhone 15 Pro Max',
        price: 135000,
        category: 'Electronics',
        location: 'Dhaka',
        description: 'Brand new condition',
        images: ['https://example.com/img.png'],
        sellerId: 'u1',
        sellerName: 'Arshu',
        sellerAvatar: 'https://example.com/avatar.png',
        createdAt: DateTime.now(),
      );

      await testScreen(tester, const MarketPlaceShellScreen(), MarketPlaceShellScreen);
      await testScreen(tester, const MarketPlaceHomeScreen(), MarketPlaceHomeScreen);
      await testScreen(tester, const MarketPlaceBuyScreen(), MarketPlaceBuyScreen);
      await testScreen(tester, const MarketPlaceCategoriesScreen(), MarketPlaceCategoriesScreen);
      await testScreen(tester, const MarketPlaceCreateListingScreen(), MarketPlaceCreateListingScreen);
      await testScreen(tester, MarketPlaceProductDetailScreen(product: dummyProduct), MarketPlaceProductDetailScreen);
      await testScreen(tester, const MarketPlaceProfileScreen(), MarketPlaceProfileScreen);
    });

    testWidgets('11. Profile, Creator Hub & Settings Suite', (tester) async {
      final dummyProfile = UserProfileDetails(name: 'SkayHigh User');

      await testScreen(tester, const UserProfileScreen(), UserProfileScreen);
      await testScreen(tester, const ChannelProfileScreen(), ChannelProfileScreen);
      await testScreen(tester, const CreatorHubScreen(), CreatorHubScreen);
      await testScreen(tester, const CreatorAnalyticsScreen(), CreatorAnalyticsScreen);
      await testScreen(tester, AboutMeBottomSheet(profile: dummyProfile), AboutMeBottomSheet);
      await testScreen(tester, ContactBasicInfoScreen(profile: dummyProfile), ContactBasicInfoScreen);
      await testScreen(tester, DetailedAboutScreen(profile: dummyProfile), DetailedAboutScreen);
      await testScreen(tester, EditProfileScreen(profile: dummyProfile), EditProfileScreen);
      await testScreen(tester, SocialLinksScreen(profile: dummyProfile), SocialLinksScreen);
      await testScreen(tester, const AppSettingsScreen(), AppSettingsScreen);
      await testScreen(tester, const AllSettingsDetailedScreen(), AllSettingsDetailedScreen);
      await testScreen(tester, const AccountSecurityScreen(), AccountSecurityScreen);
      await testScreen(tester, const PrivacySettingsScreen(), PrivacySettingsScreen);
      await testScreen(tester, const NotificationSettingsScreen(), NotificationSettingsScreen);
      await testScreen(tester, const BlockedUsersScreen(), BlockedUsersScreen);
      await testScreen(tester, const FollowersFollowingScreen(), FollowersFollowingScreen);
      await testScreen(tester, const ActivityLogScreen(), ActivityLogScreen);
      await testScreen(tester, const PostReachScreen(), PostReachScreen);
      await testScreen(tester, const DataStorageScreen(), DataStorageScreen);
      await testScreen(tester, const HelpSupportScreen(), HelpSupportScreen);
      await testScreen(tester, const SecurityAuditDashboardScreen(), SecurityAuditDashboardScreen);
      await testScreen(tester, const DeactivateDeleteScreen(), DeactivateDeleteScreen);
    });

    testWidgets('12. Video Feed, Creation, Camera & Admin', (tester) async {
      final dummyFullVideo = FullVideoModel(
        id: 'v1',
        authorId: 'u1',
        authorName: 'Tech Master',
        authorAvatar: 'https://example.com/avatar.png',
        title: 'Flutter Deep Dive',
        description: 'Comprehensive Flutter tutorial',
        category: 'Technology',
        videoUrl: 'https://example.com/video.mp4',
        thumbnailUrl: 'https://example.com/thumb.png',
        duration: '12:30',
        viewsCount: 1200,
        likesCount: 300,
        commentsCount: 45,
        sharesCount: 15,
        createdAt: DateTime.now(),
      );

      await testScreen(tester, const VideoFeedScreen(), VideoFeedScreen);
      await testScreen(tester, const ShortsFeedScreen(), ShortsFeedScreen);
      await testScreen(tester, const UploadCreateVideoScreen(), UploadCreateVideoScreen);
      await testScreen(tester, const VideoSearchSeriesScreen(), VideoSearchSeriesScreen);
      await testScreen(tester, FullVideoPlayerScreen(video: dummyFullVideo), FullVideoPlayerScreen);
      await testScreen(tester, VideoPlayerScreen(video: {'title': 'Sample Video', 'videoUrl': 'https://example.com/v.mp4'}), VideoPlayerScreen);
      await testScreen(tester, const VideoNotificationsSheet(), VideoNotificationsSheet);
      await testScreen(tester, const CreateComposerModal(), CreateComposerModal);
      await testScreen(tester, const HdCameraScreen(), HdCameraScreen);
      await testScreen(tester, const CreateUnifiedPostScreen(), CreateUnifiedPostScreen);
      await testScreen(tester, const BoostMapPreviewWidget(location: 'Dhaka', radiusKm: 10), BoostMapPreviewWidget);
      await testScreen(
        tester,
        const BoostPostWizardDialog(
          postId: 'post-1',
          authorName: 'Arshu',
          postContent: 'Exciting announcement!',
        ),
        BoostPostWizardDialog,
      );
      await testScreen(tester, const BoostWalletScreen(), BoostWalletScreen);
      await testScreen(tester, const BoostAnalyticsScreen(), BoostAnalyticsScreen);
      await testScreen(tester, const AdminDashboardScreen(), AdminDashboardScreen);
    });
  });
}
