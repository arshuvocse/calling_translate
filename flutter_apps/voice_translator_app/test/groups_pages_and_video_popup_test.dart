import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/groups_screen.dart';
import 'package:voice_translator_app/src/screens/pages_screen.dart';
import 'package:voice_translator_app/src/services/floating_video_manager.dart';
import 'package:voice_translator_app/src/widgets/floating_mini_player_overlay.dart';

class TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientResponse implements HttpClientResponse {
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
  int get contentLength => _transparentImage.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
      {Function? onError, void Function()? onDone, bool? cancelOnError}) {
    return Stream<List<int>>.fromIterable([_transparentImage]).listen(onData,
        onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget createTestApp(Widget child) {
  return ChangeNotifierProvider<AppState>(
    create: (_) => AppState(),
    child: MaterialApp(
      home: child,
    ),
  );
}

void main() {
  setUpAll(() {
    HttpOverrides.global = TestHttpOverrides();
  });

  group('Comprehensive Function Verification - Groups, Pages & Video Pop-up', () {
    // -------------------------------------------------------------------------
    // TEST 1: FloatingVideoManager - Complete Function Verification
    // -------------------------------------------------------------------------
    test('FloatingVideoManager: each and every method operates as designed', () {
      final manager = FloatingVideoManager.instance;
      manager.close(); // Reset

      expect(manager.activeVideo, isNull);
      expect(manager.isPlaying, isFalse);
      expect(manager.isMinimized, isFalse);
      expect(manager.isAudioOnly, isFalse);
      expect(manager.currentPositionSeconds, 0);

      final testVideo = FullVideoModel(
        id: 'test-vid-1',
        authorId: 'user-1',
        authorName: 'Test Author',
        authorAvatar: 'https://i.pravatar.cc/150?img=1',
        title: 'Test Flutter Pop-up Video',
        category: 'Tech',
        videoUrl: 'https://example.com/video.mp4',
        thumbnailUrl: 'https://example.com/thumb.jpg',
        duration: '12:30',
        viewsCount: 1500,
        likesCount: 120,
        commentsCount: 15,
        sharesCount: 8,
        createdAt: DateTime.now(),
      );

      // Function: playVideo (with isMinimized = true)
      manager.playVideo(testVideo, isMinimized: true, startPositionSeconds: 45);
      expect(manager.activeVideo?.id, 'test-vid-1');
      expect(manager.isPlaying, isTrue);
      expect(manager.isMinimized, isTrue);
      expect(manager.currentPositionSeconds, 45);

      // Function: togglePlayPause
      manager.togglePlayPause();
      expect(manager.isPlaying, isFalse);
      manager.togglePlayPause();
      expect(manager.isPlaying, isTrue);

      // Function: toggleAudioOnly & setAudioOnly
      manager.toggleAudioOnly();
      expect(manager.isAudioOnly, isTrue);
      manager.setAudioOnly(false);
      expect(manager.isAudioOnly, isFalse);

      // Function: updatePosition
      manager.updatePosition(90);
      expect(manager.currentPositionSeconds, 90);

      // Function: minimize
      manager.minimize();
      expect(manager.isMinimized, isTrue);

      // Function: close
      manager.close();
      expect(manager.activeVideo, isNull);
      expect(manager.isMinimized, isFalse);
      expect(manager.isPlaying, isFalse);
      expect(manager.currentPositionSeconds, 0);
    });

    // -------------------------------------------------------------------------
    // TEST 2: FloatingMiniPlayerOverlay - Widget & UI States
    // -------------------------------------------------------------------------
    testWidgets('FloatingMiniPlayerOverlay: renders controls and reacts to manager', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      final manager = FloatingVideoManager.instance;
      manager.close();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: const [
                SizedBox.expand(child: Center(child: Text('Background Screen Content'))),
                FloatingMiniPlayerOverlay(),
              ],
            ),
          ),
        ),
      );

      // When inactive, overlay should be empty (SizedBox.shrink)
      expect(find.text('Background Screen Content'), findsOneWidget);

      // Activate video pop-up
      final testVideo = FullVideoModel(
        id: 'test-pip-2',
        authorId: 'user-2',
        authorName: 'Channel Creator',
        authorAvatar: 'https://example.com/avatar2.jpg',
        title: 'Floating PiP Stream',
        category: 'Tutorial',
        videoUrl: 'https://example.com/video2.mp4',
        thumbnailUrl: 'https://example.com/thumb2.jpg',
        duration: '05:00',
        viewsCount: 3000,
        likesCount: 200,
        commentsCount: 20,
        sharesCount: 10,
        createdAt: DateTime.now(),
      );

      manager.playVideo(testVideo, isMinimized: true);
      await tester.pumpAndSettle();

      // Overlay should now be visibly rendered with title and controls
      expect(find.text('Floating PiP Stream'), findsOneWidget);
      expect(find.text('Channel Creator'), findsOneWidget);
      expect(find.byIcon(Icons.headphones_outlined), findsOneWidget);
      expect(find.byIcon(Icons.pause_circle_filled), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);

      // Programmatic and UI toggle tests
      manager.toggleAudioOnly();
      await tester.pumpAndSettle();
      expect(manager.isAudioOnly, isTrue);
      expect(find.text('AUDIO ONLY'), findsOneWidget);

      manager.togglePlayPause();
      await tester.pumpAndSettle();
      expect(manager.isPlaying, isFalse);
      expect(find.byIcon(Icons.play_circle_filled), findsOneWidget);

      // Close button test
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(manager.activeVideo, isNull);
      expect(find.text('Floating PiP Stream'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // TEST 3: GroupsScreen - Header, Filter Tabs, Action Cards, List & Badges
    // -------------------------------------------------------------------------
    testWidgets('GroupsScreen: renders exact header, tabs, action cards and groups list', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(const GroupsScreen()));
      await tester.pumpAndSettle();

      // 1. Header elements
      expect(find.text('Groups').first, findsOneWidget);
      expect(find.text('Join • Share • Grow Together'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsNWidgets(2));

      // 2. Top Filter Pills
      expect(find.text('Your Groups'), findsOneWidget);
      expect(find.text('Discover'), findsOneWidget);
      expect(find.text('Suggested'), findsOneWidget);

      // 3. 3 Quick Action Cards
      expect(find.text('Create\nGroup'), findsOneWidget);
      expect(find.text('Find\nGroups'), findsOneWidget);
      expect(find.text('Your\nInvites'), findsOneWidget);

      // 4. Section Title & Mock Groups from the Screenshot
      expect(find.text('Your Groups (5)'), findsOneWidget);
      expect(find.text('See All'), findsOneWidget);
      expect(find.text('Dreamers Community'), findsOneWidget);
      expect(find.text('Photography Lovers'), findsOneWidget);
      expect(find.text('Tech & Gadgets World'), findsOneWidget);
      expect(find.text('Health & Fitness'), findsOneWidget);
      expect(find.text('Foodies Paradise'), findsOneWidget);

      // Unread posts pill badges (🔵 2 new posts, etc.)
      expect(find.text('2 new posts'), findsOneWidget);
      expect(find.text('5 new posts'), findsOneWidget);
      expect(find.text('12 new posts'), findsOneWidget);

      // 5. Promo Banner & 6-Tab Bottom Navigation Bar
      expect(find.text('Groups / Communities'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Friends'), findsOneWidget);
      expect(find.text('Marketplace'), findsOneWidget);
      expect(find.text('Reels'), findsOneWidget);
      expect(find.text('Menu'), findsOneWidget);

      // 6. Test Search Bar Toggle Functionality
      await tester.tap(find.byIcon(Icons.search_rounded).first);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);

      // Filter by "tech"
      await tester.enterText(find.byType(TextField), 'tech');
      await tester.pumpAndSettle();
      expect(find.text('Tech & Gadgets World'), findsOneWidget);
      expect(find.text('Photography Lovers'), findsNothing);

      // Close search bar
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text('Photography Lovers'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 4: PagesScreen - Header, Filter Tabs, Action Cards, List & Insights
    // -------------------------------------------------------------------------
    testWidgets('PagesScreen: renders exact header, tabs, action cards and pages list', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(const PagesScreen()));
      await tester.pumpAndSettle();

      // 1. Header elements
      expect(find.text('Pages'), findsOneWidget);
      expect(find.text('Create • Manage • Grow'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);

      // 2. Top Filter Pills
      expect(find.text('Your Pages'), findsOneWidget);
      expect(find.text('Discover'), findsOneWidget);
      expect(find.text('Suggested'), findsOneWidget);
      expect(find.text('Liked'), findsOneWidget);

      // 3. 3 Quick Action Cards
      expect(find.text('Create\nPage'), findsOneWidget);
      expect(find.text('Manage'), findsOneWidget);
      expect(find.text('Page\nInsights'), findsOneWidget);

      // 4. Section Title & Mock Pages from the Screenshot
      expect(find.text('Your Pages (6)'), findsOneWidget);
      expect(find.text("Kisma's Fashion House"), findsOneWidget);
      expect(find.text('Travel With Us'), findsOneWidget);
      expect(find.text('Tech Zone'), findsOneWidget);
      expect(find.text('Food Gallery'), findsOneWidget);
      expect(find.text('Motivation Hub'), findsOneWidget);
      expect(find.text('Green Life'), findsOneWidget);

      // Follower counts
      expect(find.text('28K followers  •  Business'), findsOneWidget);
      expect(find.text('76K followers  •  Travel'), findsOneWidget);

      // 5. Test Quick Action Card: Page Insights Modal
      await tester.tap(find.text('Page\nInsights'));
      await tester.pumpAndSettle();
      expect(find.text('Page Insights & Analytics'), findsOneWidget);
      expect(find.text('Post Reach'), findsOneWidget);
      expect(find.text('Page Views'), findsOneWidget);

      // Dismiss bottom sheet modal
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      // 6. Test Tab Switching to "Liked"
      await tester.ensureVisible(find.text('Liked'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Liked'));
      await tester.pumpAndSettle();
      expect(find.text('Liked Pages (4)'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 5: Interactive Group & Page Creation Functions
    // -------------------------------------------------------------------------
    testWidgets('GroupsScreen: Create modal forms work and update lists', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(const GroupsScreen()));
      await tester.pumpAndSettle();

      // Tap top-right + button
      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pumpAndSettle();

      expect(find.text('Create New Group'), findsOneWidget);
      expect(find.text('Public').last, findsOneWidget);
      expect(find.text('Private').last, findsOneWidget);

      // Enter group name
      await tester.enterText(find.byType(TextField), 'Antigravity Coders');
      await tester.tap(find.text('Create Group').last);
      await tester.pumpAndSettle();

      // Newly created group should now be displayed in the list
      expect(find.text('Antigravity Coders'), findsOneWidget);
      expect(find.text('Group "Antigravity Coders" created successfully!'), findsOneWidget);
    });
  });
}
