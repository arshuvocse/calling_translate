import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/api_client.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/call_audio_feedback.dart';
import 'package:voice_translator_app/src/incoming_ringtone.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/screens/active_rooms_screen.dart';
import 'package:voice_translator_app/src/screens/create_unified_post_screen.dart';
import 'package:voice_translator_app/src/screens/friends_screen.dart';
import 'package:voice_translator_app/src/screens/home_feed_screen.dart';
import 'package:voice_translator_app/src/screens/signal_chat_list_screen.dart';
import 'package:voice_translator_app/src/screens/video_room_screen.dart';
import 'package:voice_translator_app/src/screens/voice_room_screen.dart';
import 'package:voice_translator_app/src/services/audio_playback_queue.dart';
import 'package:voice_translator_app/src/services/group_conference_service.dart';
import 'package:voice_translator_app/src/services/language_config.dart';
import 'package:voice_translator_app/src/services/mesh_network_manager.dart';
import 'package:voice_translator_app/src/services/offline_messaging_queue.dart';
import 'package:voice_translator_app/src/services/realtime_voice_changer_service.dart';

final Uint8List _kTransparentImage = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44,
  0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D,
  0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42,
  0x60, 0x82,
]);

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;
  @override
  void addCredentials(Uri url, String realm, HttpClientCredentials credentials) {}
  @override
  void addProxyCredentials(String host, int port, String realm, HttpClientCredentials credentials) {}
  @override
  set authenticate(Future<bool> Function(Uri url, String scheme, String? realm)? f) {}
  @override
  set authenticateProxy(Future<bool> Function(String host, int port, String scheme, String? realm)? f) {}
  @override
  set badCertificateCallback(bool Function(X509Certificate cert, String host, int port)? callback) {}
  @override
  void close({bool force = false}) {}
  @override
  set findProxy(String Function(Uri url)? f) {}
  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async => _MockHttpClientRequest();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _MockHttpHeaders();
  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientResponse implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _kTransparentImage.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_kTransparentImage).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapApp(Widget child) {
  final state = AppState()
    ..currentUser = AuthUser(
      userId: '11111111-1111-1111-1111-111111111111',
      displayName: 'Test User',
      email: 'test@skayhigh.app',
      token: 'demo-token-qa',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
    );
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    HttpOverrides.global = _TestHttpOverrides();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (call) async => 1,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async => 1,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'),
      (call) async {
        if (call.method == 'hasPermission') return false;
        return null;
      },
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('7 Critical Fixes Verification', () {
    test('Fix 1: Voice changer DSP transforms PCM audio and AudioPlaybackQueue updates preset', () {
      final preset = RealtimeVoiceChangerService.byId('deep_studio');
      expect(preset.isIdentity, isFalse);
      expect(preset.pitchSemitones, -4.5);

      final pcm = Uint8List(3200);
      for (int i = 0; i < pcm.length; i += 2) {
        pcm[i] = (i * 13) & 0xFF;
        pcm[i + 1] = 0x10;
      }
      final transformed = RealtimeVoiceChangerService.transformPcm16(pcm, preset);
      expect(transformed.length, pcm.length);
      expect(transformed, isNot(equals(pcm)));

      final queue = AudioPlaybackQueue();
      queue.setVoicePreset(preset);
      expect(queue.voicePreset.id, 'deep_studio');
    });

    test('Fix 2: GroupConferenceService supports multi-country language selection & deterministic room GUID', () async {
      final g1 = GroupConferenceService.resolveRoomGuid('Global-Room-BD');
      final g2 = GroupConferenceService.resolveRoomGuid('global-room-bd');
      expect(g1, g2);
      expect(g1.length, 36);

      final service = GroupConferenceService(
        api: ApiClient(),
        token: 'demo-token-qa',
        myUserId: 'u-bn',
        myDisplayName: 'Bangla Host',
        roomName: 'World Summit',
        roomIdOrCode: 'Global-Room-BD',
        isVideoRoom: true,
        initialLanguageCode: 'bn-BD',
      );
      await service.connect();
      expect(service.myLanguage.code, 'bn-BD');
      await service.setMyLanguage(LanguageConfig.resolve('ja-JP'));
      expect(service.myLanguage.code, 'ja-JP');
      expect(service.activeCountries.any((c) => c.code == 'ja-JP'), isTrue);
      service.dispose();
    });

    testWidgets('Fix 2 UI: VoiceRoomScreen and VideoRoomScreen render real controls with 0 fake data', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(_wrapApp(const VoiceRoomScreen(roomName: 'Fresh Room')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Fresh Room'), findsWidgets);
      expect(find.text('Nusrat'), findsNothing);
      expect(find.text('Rasel'), findsNothing);

      await tester.pumpWidget(_wrapApp(const VideoRoomScreen(roomName: 'Fresh Video Conf')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Fresh Video Conf'), findsWidgets);
      expect(find.text('25:48'), findsNothing);
    });

    test('Fix 3: IncomingRingtone and CallAudioFeedback start/stop cleanly', () async {
      await IncomingRingtone.start();
      await IncomingRingtone.stop();
      final feedback = CallAudioFeedback();
      await feedback.startRingingBeeps();
      feedback.stopRingingBeeps();
      await feedback.playConnected();
      feedback.dispose();
    });

    testWidgets('Fix 4 & 5: Feeds, Friends, ActiveRooms, and Post Composer start completely clean without demo data', (tester) async {
      expect(QuickVideoModel.fromJson({}).videoUrl, isEmpty);
      expect(FullVideoModel.fromJson({}).videoUrl, isEmpty);
      expect(QuickVideoModel.fromJson({}).viewsCount, 0);

      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(_wrapApp(const HomeFeedScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('No posts yet'), findsOneWidget);
      expect(find.text('Md Babu Sarder'), findsNothing);
      expect(find.text('Sadia Islam'), findsNothing);

      await tester.pumpWidget(_wrapApp(const FriendsScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tanvir Ahmed'), findsNothing);
      expect(find.text('Alteen Islam'), findsNothing);

      await tester.pumpWidget(_wrapApp(const ActiveRoomsScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('MTG-VOX99'), findsNothing);

      await tester.pumpWidget(_wrapApp(const CreateUnifiedPostScreen(initialTabIndex: 1)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('My Travel Vlog | Episode 1'), findsNothing);
      expect(find.text('Travel Diaries'), findsNothing);
    });

    test('Fix 6: OfflineMessagingQueue and MeshNetworkManager work offline with persistence and zero mock contacts', () async {
      final queue = OfflineMessagingQueue.instance;
      await queue.ensureInitialized();
      final queued = queue.enqueueMessage(
        senderUserId: 'u1',
        recipientUserId: 'u2-offline',
        message: 'Hello offline test',
      );
      expect(queued.deliveryStatus, 'Pending');
      final cached = await queue.getCachedMessagesForPeer('u2-offline');
      expect(cached.any((m) => m.message == 'Hello offline test'), isTrue);

      final mesh = MeshNetworkManager.instance;
      await mesh.ensureInitialized();
      mesh.syncUserIdentity(userId: 'u1', displayName: 'Real Owner');
      expect(mesh.myUserName, 'Real Owner');
      expect(mesh.conversations.where((c) => c.title == 'Arafat Rahman'), isEmpty);

      mesh.sendMessage(
        'conv_peer99',
        'Mesh ping offline',
        conversationTitle: 'Offline Buddy',
        conversationType: 'direct',
      );
      expect(mesh.getMessagesFor('conv_peer99').last.content, 'Mesh ping offline');
    });

    testWidgets('Fix 7: SignalChatListScreen hides Locked Chats until repeated top pull-down', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      await tester.pumpWidget(_wrapApp(const SignalChatListScreen()));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Locked Chats'), findsNothing);
      expect(find.text('Locked 🔒'), findsOneWidget);

      final list = find.byType(ListView).last;
      await tester.drag(list, const Offset(0, 160));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Pull down again to reveal Locked Chats'), findsOneWidget);

      await tester.drag(list, const Offset(0, 160));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Locked Chats'), findsOneWidget);
    });
  });
}
