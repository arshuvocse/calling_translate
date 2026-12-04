import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'models.dart';
import 'services/global_countries_data.dart';
import 'services/offline_messaging_queue.dart';

class AppState extends ChangeNotifier {
  static const _authUserKey = 'auth_user';
  static const _themeModeKey = 'skayhigh_theme_mode_v1';

  final api = ApiClient();
  AuthUser? currentUser;
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;
  List<AppUser> users = [];
  List<RoomModel> rooms = [];
  List<SpaceModel> spaces = [];
  DashboardSummaryModel? galaxySummary;
  ChannelModel? myChannel;
  List<PostModel> channelPosts = [];
  List<LiveStreamModel> liveStreams = [];
  List<FullVideoModel> uploadedVideos = [];
  bool loading = false;
  bool initialized = false;
  String? error;

  void addUploadedVideo(FullVideoModel video) {
    uploadedVideos.insert(0, video);
    notifyListeners();
  }

  bool get isAuthenticated => currentUser != null;

  Future<void> restoreSession() async {
    loading = true;
    notifyListeners();

    try {
      final preferences = await SharedPreferences.getInstance();
      final savedTheme = preferences.getString(_themeModeKey);
      if (savedTheme == 'light') {
        _themeMode = ThemeMode.light;
      } else if (savedTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      } else {
        _themeMode = ThemeMode.system;
      }
      final savedAuth = preferences.getString(_authUserKey);
      if (savedAuth != null) {
        currentUser = AuthUser.fromJson(jsonDecode(savedAuth) as Map<String, dynamic>);
        unawaited(_loadInitialAppData());
      }
    } catch (_) {
      await _clearSavedSession();
      currentUser = null;
      users = [];
      rooms = [];
      spaces = [];
      galaxySummary = null;
      myChannel = null;
      channelPosts = [];
      liveStreams = [];
    } finally {
      initialized = true;
      loading = false;
      notifyListeners();
    }
  }

  bool get hasAuthenticatedBackendToken {
    final token = currentUser?.token ?? '';
    return token.isNotEmpty && !token.startsWith('demo-');
  }

  Future<void> _loadInitialAppData() async {
    final tasks = <Future<void>>[
      loadChannelPosts().catchError((_) {}),
      loadLiveStreams().catchError((_) {}),
    ];
    if (hasAuthenticatedBackendToken) {
      final token = currentUser!.token;
      tasks.addAll([
        syncCurrentUserLanguagesFromServer().catchError((_) {}),
        OfflineMessagingQueue.instance.syncPending(api, token).then((_) {}).catchError((_) {}),
        loadUsers().catchError((_) {}),
        loadRooms().catchError((_) {}),
        loadSpaces().catchError((_) {}),
        loadGalaxySummary().catchError((_) {}),
        loadMyChannel().catchError((_) {}),
      ]);
    }
    await Future.wait(tasks);
  }

  Future<void> syncCurrentUserLanguagesFromServer() async {
    final user = currentUser;
    if (user == null || !hasAuthenticatedBackendToken) return;
    final profile = await api.fetchMyProfile(user.token);
    if (profile == null) return;
    if (profile.preferredSourceLanguage != user.preferredSourceLanguage ||
        profile.preferredTargetLanguage != user.preferredTargetLanguage ||
        profile.displayName != user.displayName ||
        profile.isVerified != user.isVerified ||
        (profile.role != null && profile.role != user.role) ||
        (profile.phoneNumber != null && profile.phoneNumber != user.phoneNumber)) {
      final updatedUser = AuthUser(
        userId: user.userId,
        displayName: profile.displayName.isNotEmpty ? profile.displayName : user.displayName,
        email: user.email,
        token: user.token,
        username: profile.username ?? user.username,
        avatarUrl: profile.avatarUrl ?? user.avatarUrl,
        phoneNumber: profile.phoneNumber ?? user.phoneNumber,
        isVerified: profile.isVerified,
        role: (profile.role != null && profile.role!.isNotEmpty) ? profile.role! : user.role,
        preferredSourceLanguage: profile.preferredSourceLanguage.isNotEmpty
            ? profile.preferredSourceLanguage
            : user.preferredSourceLanguage,
        preferredTargetLanguage: profile.preferredTargetLanguage.isNotEmpty
            ? profile.preferredTargetLanguage
            : user.preferredTargetLanguage,
      );
      currentUser = updatedUser;
      await _saveSession(updatedUser);
      notifyListeners();
    }
  }

  Future<void> loginAsDemo() async {
    currentUser = AuthUser(
      userId: '11111111-1111-1111-1111-111111111111',
      displayName: 'Babu (Galaxy Tester)',
      email: 'babu@test.com',
      token: 'demo-token-qa',
      username: 'babu',
      preferredSourceLanguage: 'bn-BD',
      preferredTargetLanguage: 'en-US',
    );
    await _saveSession(currentUser!);
    await _loadInitialAppData();
    notifyListeners();
  }

  Future<void> login(String emailOrUsername, String password) async {
    await _run(() async {
      currentUser = await api.login(emailOrUsername, password);
      await _saveSession(currentUser!);
      await _loadInitialAppData();
    });
  }

  Future<void> register(String displayName, String email, String password, String sourceLanguage, String targetLanguage, {String? username, String? phone}) async {
    await _run(() async {
      currentUser = await api.register(
        displayName: displayName,
        email: email,
        password: password,
        sourceLanguage: sourceLanguage,
        targetLanguage: targetLanguage,
        username: username,
        phone: phone,
      );
      await _saveSession(currentUser!);
      await _loadInitialAppData();
    });
  }

  Future<void> loadUsers() async {
    final token = currentUser?.token;
    if (token == null) return;
    users = await api.users(token);
    notifyListeners();
  }

  Future<void> loadRooms() async {
    final token = currentUser?.token;
    if (token == null) return;
    rooms = await api.fetchRooms(token);
    notifyListeners();
  }

  Future<RoomModel?> createRoom(String name, String roomType) async {
    final token = currentUser?.token;
    if (token == null) return null;
    final created = await api.createRoom(token, name, roomType);
    if (created != null) {
      rooms.insert(0, created);
      notifyListeners();
    }
    return created;
  }

  Future<void> loadSpaces() async {
    final token = currentUser?.token;
    if (token == null) return;
    spaces = await api.fetchSpaces(token);
    notifyListeners();
  }

  Future<SpaceModel?> createSpace(String name, String category) async {
    final token = currentUser?.token;
    if (token == null) return null;
    final created = await api.createSpace(token, name, category);
    if (created != null) {
      spaces.insert(0, created);
      notifyListeners();
    }
    return created;
  }

  Future<SpaceModel?> joinSpace(String code) async {
    final token = currentUser?.token;
    if (token == null) return null;
    final joined = await api.joinSpace(token, code);
    if (joined != null) {
      await loadSpaces();
    }
    return joined;
  }

  Future<void> loadGalaxySummary() async {
    final token = currentUser?.token;
    if (token == null) return;
    galaxySummary = await api.fetchDashboardSummary(token);
    notifyListeners();
  }

  Future<bool> likeVideo(String videoId, {bool? unlike}) async {
    return await api.likeVideo(videoId, token: currentUser?.token, unlike: unlike);
  }

  Future<VideoCommentModel?> addVideoComment(String videoId, String commentText) async {
    return await api.postVideoComment(videoId, commentText, currentUser?.userId, token: currentUser?.token);
  }

  Future<void> loadMyChannel() async {
    final token = currentUser?.token;
    if (token == null) return;
    myChannel = await api.fetchMyChannel(token);
    notifyListeners();
  }

  Future<ChannelModel?> createChannel({required String name, String? handle, String? description}) async {
    final token = currentUser?.token;
    if (token == null) return null;
    final created = await api.createChannel(token, name: name, handle: handle, description: description);
    if (created != null) {
      myChannel = created;
      notifyListeners();
    }
    return created;
  }

  Future<void> loadChannelPosts() async {
    channelPosts = await api.fetchChannelPosts();
    notifyListeners();
  }

  Future<PostModel?> publishChannelPost(String content, {String? imageUrl}) async {
    final token = currentUser?.token;
    if (token == null) return null;
    final post = await api.createChannelPost(token, content, imageUrl: imageUrl, channelId: myChannel?.id);
    if (post != null) {
      channelPosts.insert(0, post);
      notifyListeners();
    }
    return post;
  }

  Future<bool> likeChannelPost(String postId) async {
    return await api.likeChannelPost(postId, token: currentUser?.token);
  }

  Future<void> loadLiveStreams() async {
    liveStreams = await api.fetchLiveStreams();
    notifyListeners();
  }

  Future<LiveStreamModel?> startLiveStream(String title, {String? category}) async {
    final token = currentUser?.token;
    if (token == null) return null;
    final stream = await api.startLiveStream(token, title: title, category: category);
    if (stream != null) {
      liveStreams.insert(0, stream);
      notifyListeners();
    }
    return stream;
  }

  Future<bool> endLiveStream(String streamId) async {
    final token = currentUser?.token;
    if (token == null) return false;
    final success = await api.endLiveStream(token, streamId);
    if (success) {
      liveStreams.removeWhere((x) => x.id == streamId);
      notifyListeners();
    }
    return success;
  }

  Future<List<PostCommentModel>> getPostComments(String postId) async {
    return await api.fetchPostComments(postId);
  }

  Future<PostCommentModel?> addPostComment(String postId, String commentText) async {
    final token = currentUser?.token;
    if (token == null) return null;
    return await api.addPostComment(token, postId, commentText);
  }

  Future<List<LiveChatMessageModel>> getLiveStreamChats(String streamId) async {
    return await api.fetchLiveStreamChats(streamId);
  }

  Future<LiveChatMessageModel?> sendLiveStreamChat(String streamId, String message) async {
    final token = currentUser?.token;
    if (token == null) return null;
    return await api.sendLiveStreamChat(token, streamId, message);
  }

  void setErrorMessage(String? msg) {
    error = msg;
    notifyListeners();
  }

  Future<void> updateCurrentUserProfile({
    String? displayName,
    String? avatarUrl,
  }) async {
    final user = currentUser;
    if (user == null) return;
    final updatedUser = AuthUser(
      userId: user.userId,
      displayName: (displayName != null && displayName.trim().isNotEmpty)
          ? displayName.trim()
          : user.displayName,
      email: user.email,
      token: user.token,
      username: user.username,
      avatarUrl: (avatarUrl != null && avatarUrl.trim().isNotEmpty)
          ? avatarUrl.trim()
          : user.avatarUrl,
      phoneNumber: user.phoneNumber,
      isVerified: user.isVerified,
      role: user.role,
      preferredSourceLanguage: user.preferredSourceLanguage,
      preferredTargetLanguage: user.preferredTargetLanguage,
    );
    currentUser = updatedUser;
    await _saveSession(updatedUser);
    notifyListeners();
  }

  Future<bool> updateLanguagesAndRegion(String sourceLanguage, String targetLanguage) async {
    final user = currentUser;
    if (user == null) return false;
    final srcLower = sourceLanguage.toLowerCase();
    final srcRegion = srcLower.contains('-') ? srcLower.split('-').last.toUpperCase() : '';
    final matchedCountry = GlobalCountriesData.allCountries
            .where((c) => c.defaultLanguageCode.toLowerCase() == srcLower)
            .firstOrNull ??
        GlobalCountriesData.allCountries
            .where((c) => srcRegion.isNotEmpty && c.code.toUpperCase() == srcRegion)
            .firstOrNull;
    final updatedUser = AuthUser(
      userId: user.userId,
      displayName: user.displayName,
      email: user.email,
      token: user.token,
      username: user.username,
      avatarUrl: user.avatarUrl,
      phoneNumber: user.phoneNumber,
      isVerified: user.isVerified,
      role: user.role,
      preferredSourceLanguage: sourceLanguage,
      preferredTargetLanguage: targetLanguage,
    );
    currentUser = updatedUser;
    await _saveSession(updatedUser);
    notifyListeners();
    if (!hasAuthenticatedBackendToken) return true;
    return await api.updateProfile(
      updatedUser.token,
      country: matchedCountry?.name,
      sourceLanguage: sourceLanguage,
      targetLanguage: targetLanguage,
    );
  }

  Future<void> logout() async {
    await _clearSavedSession();
    currentUser = null;
    users = [];
    rooms = [];
    spaces = [];
    galaxySummary = null;
    myChannel = null;
    channelPosts = [];
    liveStreams = [];
    notifyListeners();
  }


  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    try {
      final preferences = await SharedPreferences.getInstance();
      final value = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await preferences.setString(_themeModeKey, value);
    } catch (_) {}
  }

  Future<void> _saveSession(AuthUser user) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_authUserKey, jsonEncode(user.toJson()));
  }

  Future<void> _clearSavedSession() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_authUserKey);
  }

  Future<void> _run(Future<void> Function() action) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
