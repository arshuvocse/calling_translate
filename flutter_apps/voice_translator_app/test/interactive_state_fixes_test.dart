import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/screens/friends_screen.dart';
import 'package:voice_translator_app/src/screens/live_hub_screen.dart';
import 'package:voice_translator_app/src/screens/story_viewer_screen.dart';
import 'package:voice_translator_app/src/screens/user_profile_screen.dart';

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _TestHttpClient();
}

class _TestHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _TestHttpRequest(url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) async => _TestHttpRequest(url);
  @override
  Future<HttpClientRequest> openUrl(String m, Uri url) async => _TestHttpRequest(url);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _TestHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map = {
    'content-type': ['application/json; charset=utf-8'],
  };
  @override
  List<String>? operator [](String name) => _map[name.toLowerCase()];
  @override
  String? value(String name) => _map[name.toLowerCase()]?.first;
  @override
  void forEach(void Function(String name, List<String> values) action) => _map.forEach(action);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _TestHttpRequest implements HttpClientRequest {
  final Uri url;
  _TestHttpRequest(this.url);
  @override
  final HttpHeaders headers = _TestHttpHeaders();
  @override
  void add(List<int> data) {}
  @override
  void write(Object? obj) {}
  @override
  Future addStream(Stream<List<int>> stream) async {}
  @override
  Future<HttpClientResponse> close() async {
    final path = url.path.toLowerCase();
    final host = url.host.toLowerCase();
    if (host.contains('pravatar') ||
        host.contains('unsplash') ||
        path.endsWith('.png') ||
        path.endsWith('.jpg')) {
      return _TestHttpResponse(_png1x1);
    }
    return _TestHttpResponse('[]'.codeUnits);
  }

  static final _png1x1 = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _TestHttpResponse implements HttpClientResponse {
  final List<int> _bytes;
  _TestHttpResponse(this._bytes);
  @override
  final HttpHeaders headers = _TestHttpHeaders();
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(_bytes).listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );
  @override
  Stream<S> transform<S>(StreamTransformer<List<int>, S> streamTransformer) =>
      Stream<List<int>>.value(_bytes).transform(streamTransformer);
  @override
  dynamic noSuchMethod(Invocation invocation) => Stream<List<int>>.value(_bytes);
}

Widget _wrapWithState(Widget child) {
  final state = AppState();
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(home: child),
  );
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = _TestHttpOverrides();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('FriendsScreen Suggestions Add friend toggles to Request sent and Cancel', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_wrapWithState(const FriendsScreen(
      initialSuggestions: [
        {'id': 'sug-test-1', 'name': 'Test Friend', 'avatar': '', 'mutualCount': 2},
      ],
    )));
    await tester.pump(const Duration(milliseconds: 300));

    // Switch to Suggestions tab
    await tester.tap(find.text('Suggestions').first);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('People you may know'), findsOneWidget);
    final addButtons = find.text('Add friend');
    expect(addButtons, findsWidgets);

    // Tap the first Add friend button
    await tester.tap(addButtons.first);
    await tester.pump(const Duration(milliseconds: 200));

    // Must immediately show Request sent and Cancel on that suggestion
    expect(find.text('Request sent'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    // Tap Cancel to revert back
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Request sent'), findsNothing);
    expect(find.text('Cancel'), findsNothing);
  });

  testWidgets('UserProfileScreen Add Friend icon button toggles request state', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_wrapWithState(const UserProfileScreen(userId: 'target-user-42')));
    await tester.pumpAndSettle();

    final addFriendBtn = find.byIcon(Icons.person_add_outlined);
    expect(addFriendBtn, findsOneWidget);

    await tester.ensureVisible(addFriendBtn);
    await tester.tap(addFriendBtn);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.how_to_reg_rounded), findsOneWidget);

    // Toggle back
    await tester.tap(find.byIcon(Icons.how_to_reg_rounded));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.person_add_outlined), findsOneWidget);
  });

  testWidgets('StoryViewerScreen like heart toggles state', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_wrapWithState(const StoryViewerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('FriendsScreen and LiveHubScreen guard back button against root pop', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // When FriendsScreen is the root route (canPop == false), back icon must not appear.
    await tester.pumpWidget(_wrapWithState(const FriendsScreen(
      initialSuggestions: [
        {'id': 'sug-test-1', 'name': 'Test Friend', 'avatar': '', 'mutualCount': 2},
      ],
    )));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);

    // When LiveHubScreen is the root route (canPop == false), back icon must not appear.
    await tester.pumpWidget(_wrapWithState(const LiveHubScreen()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsNothing);

    // When LiveHubScreen is pushed onto a parent route, back icon appears and pops back safely.
    await tester.pumpWidget(_wrapWithState(
      Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LiveHubScreen()),
              );
            },
            child: const Text('Open LiveHub'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open LiveHub'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Open LiveHub'), findsOneWidget);
  });
}

