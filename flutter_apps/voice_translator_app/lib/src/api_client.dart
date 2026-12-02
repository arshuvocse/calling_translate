import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'models.dart';
import 'models/creator_dashboard_models.dart';
import 'models/boost_models.dart';
import 'models/community_models.dart';

class ApiClient {
  Future<AuthUser> register({
    required String displayName,
    required String email,
    required String password,
    required String sourceLanguage,
    required String targetLanguage,
    String? username,
    String? phone,
  }) async {
    final response = await http.post(
      AppConfig.api('/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'displayName': displayName,
        'email': email,
        'password': password,
        'sourceLanguage': sourceLanguage,
        'targetLanguage': targetLanguage,
        'username': username,
        'phoneNumber': phone,
        'phone': phone,
      }),
    );
    return _decodeAuth(response);
  }

  Future<AuthUser> login(String emailOrUsername, String password) async {
    final response = await http.post(
      AppConfig.api('/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': emailOrUsername,
        'username': emailOrUsername,
        'password': password,
      }),
    );
    return _decodeAuth(response);
  }

  Future<UsernameCheckResult?> checkUsername(String username) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/users/check-username'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username}),
      );
      if (response.statusCode < 400) {
        return UsernameCheckResult.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<AppUser?> fetchUserByUsername(String username, {String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/users/username/$username'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      );
      if (response.statusCode < 400) {
        return AppUser.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<List<AppUser>> users(String token) async {
    final response = await http
        .get(
          AppConfig.api('/api/users'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode >= 400) throw Exception(response.body);
    final list = jsonDecode(response.body) as List<dynamic>;
    return list.map((x) => AppUser.fromJson(x as Map<String, dynamic>)).toList();
  }

  Future<AppUser?> fetchUserProfile(String token, String userId) async {
    try {
      final response = await http
          .get(
            AppConfig.api('/api/users/$userId'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 400) {
        return AppUser.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<AppUser?> fetchMyProfile(String token) async {
    try {
      final response = await http
          .get(
            AppConfig.api('/api/users/me'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 400) {
        return AppUser.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> updateProfile(String token, {
    String? displayName,
    String? bio,
    String? country,
    String? username,
    String? avatarUrl,
    String? coverPhotoUrl,
    String? sourceLanguage,
    String? targetLanguage,
    String? profession,
    String? company,
    String? skillsJson,
    String? websiteUrl,
    String? socialLinksJson,
    bool? isPrivateProfile,
    String? allowDirectMessages,
    bool? showOnlineStatus,
    bool? showLastSeen,
  }) async {
    try {
      final payload = jsonEncode({
        'displayName': displayName,
        'bio': bio,
        'country': country,
        'username': username,
        'avatarUrl': avatarUrl,
        'coverPhotoUrl': coverPhotoUrl,
        'preferredSourceLanguage': sourceLanguage,
        'preferredTargetLanguage': targetLanguage,
        'profession': profession,
        'company': company,
        'skillsJson': skillsJson,
        'websiteUrl': websiteUrl,
        'socialLinksJson': socialLinksJson,
        'isPrivateProfile': isPrivateProfile,
        'allowDirectMessages': allowDirectMessages,
        'showOnlineStatus': showOnlineStatus,
        'showLastSeen': showLastSeen,
      });
      final headers = {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'};
      final uri = AppConfig.api('/api/users/profile');
      // Use POST first (Plesk IIS 10 WebDAV blocks PUT on some configs), with PUT fallback.
      var response = await http
          .post(uri, headers: headers, body: payload)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 405) {
        response = await http
            .put(uri, headers: headers, body: payload)
            .timeout(const Duration(seconds: 15));
      }
      if (response.statusCode >= 400) {
        debugPrint('[ApiClient] updateProfile failed: ${response.statusCode} ${response.body}');
        return false;
      }
      return true;
    } catch (e) {
      debugPrint('[ApiClient] updateProfile error: $e');
      return false;
    }
  }

  // --- Home Feed & Discovery ---
  Future<Map<String, dynamic>?> fetchHomeFeed(String? token) async {
    try {
      final response = await http
          .get(
            AppConfig.api('/api/feed/home'),
            headers: token != null ? {'Authorization': 'Bearer $token'} : {},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> fetchTrending(String? token) async {
    try {
      final response = await http
          .get(
            AppConfig.api('/api/feed/trending'),
            headers: token != null ? {'Authorization': 'Bearer $token'} : {},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  // --- Posts System ---
  Future<List<PostModel>> fetchPosts({String? token, int page = 1}) async {
    try {
      final response = await http
          .get(
            AppConfig.api('/api/posts?page=$page'),
            headers: token != null ? {'Authorization': 'Bearer $token'} : {},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => PostModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<PostModel?> createPost(String token, {
    required String content,
    String? imageUrl,
    String? mediaUrlsJson,
    String? postType,
    String? pollDataJson,
    String? locationName,
    String? privacy,
    String? filterConfig,
    String? originalLanguage,
    String? channelId,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/posts'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'content': content,
          'imageUrl': imageUrl,
          'mediaUrlsJson': mediaUrlsJson,
          'postType': postType,
          'pollDataJson': pollDataJson,
          'locationName': locationName,
          'privacy': privacy,
          'filterConfig': filterConfig,
          'originalLanguage': originalLanguage,
          'channelId': channelId,
        }),
      );
      if (response.statusCode < 400) {
        return PostModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> togglePostReaction(String token, String postId, String reactionType) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/posts/$postId/reactions'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'reactionType': reactionType}),
      );
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<List<PostCommentModel>> fetchPostComments(String postId, {String sort = 'Newest'}) async {
    try {
      final response = await http.get(AppConfig.api('/api/posts/$postId/comments?sort=$sort'));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => PostCommentModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<PostCommentModel?> addPostComment(String token, String postId, String content) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/posts/$postId/comments'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'content': content}),
      );
      if (response.statusCode < 400) {
        return PostCommentModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<CommentReplyModel?> addCommentReply(String token, String postId, String commentId, String content) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/posts/$postId/comments/$commentId/replies'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'content': content}),
      );
      if (response.statusCode < 400) {
        return CommentReplyModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<String?> translatePost(String postId, String targetLang) async {
    try {
      final response = await http.post(AppConfig.api('/api/posts/$postId/translate?targetLang=$targetLang'));
      if (response.statusCode < 400) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['translatedText']?.toString();
      }
    } catch (_) {}
    return null;
  }

  /// Detects dominant script when sourceLanguage is `'auto'` so translation APIs receive a valid ISO code.
  static String _detectScriptLanguageCode(String text, String fallbackTarget) {
    if (RegExp(r'[\u0980-\u09FF]').hasMatch(text)) return 'bn';
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(text)) return 'ar';
    if (RegExp(r'[\u0900-\u097F]').hasMatch(text)) return 'hi';
    if (RegExp(r'[\u4E00-\u9FFF]').hasMatch(text)) return 'zh';
    if (RegExp(r'[\u3040-\u30FF]').hasMatch(text)) return 'ja';
    if (RegExp(r'[\uAC00-\uD7AF]').hasMatch(text)) return 'ko';
    if (RegExp(r'[\u0400-\u04FF]').hasMatch(text)) return 'ru';
    return fallbackTarget == 'en' ? 'bn' : 'en';
  }

  /// Translates free-form text via backend Google/Gemini translation API, with fallback to MyMemory.
  /// Returns `null` if translation fails rather than fabricating placeholder text.
  Future<String?> translateText(
    String text, {
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';

    final tgt = targetLanguage.split('-').first.trim().toLowerCase();
    var src = sourceLanguage.split('-').first.trim().toLowerCase();
    if (src.isEmpty || src == 'auto') {
      src = _detectScriptLanguageCode(trimmed, tgt);
    }
    if (src == tgt) return trimmed;

    // 1. High-speed backend translation API (Google Cloud Translation / Gemini)
    try {
      final response = await http.post(
        AppConfig.api('/api/calls/translate-text'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'text': trimmed,
          'sourceLanguage': sourceLanguage,
          'targetLanguage': targetLanguage,
        }),
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode < 400) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final translated = data['translatedText']?.toString().trim();
        if (translated != null && translated.isNotEmpty) {
          return translated;
        }
      }
    } catch (_) {}

    // 2. Fallback to MyMemory translation API
    try {
      final uri = Uri.https('api.mymemory.translated.net', '/get', {
        'q': trimmed,
        'langpair': '$src|$tgt',
      });
      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode < 400) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final statusNum = int.tryParse(data['responseStatus']?.toString() ?? '200');
        if (statusNum != null && statusNum >= 400) {
          return null;
        }
        final respData = data['responseData'];
        if (respData is Map<String, dynamic>) {
          final translated = respData['translatedText']?.toString().trim();
          if (translated != null && translated.isNotEmpty) {
            return translated;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  /// Executes real-time speech translation pipeline endpoint (`/api/Calls/test-pipeline`)
  /// using base64 PCM16 audio and returns recognized/translated text + synthesized audio.
  Future<Map<String, dynamic>?> testSpeechTranslationPipeline({
    required String token,
    required String callSessionId,
    required String senderUserId,
    required String sourceLanguage,
    required String targetLanguage,
    required String audioBase64,
    int sequence = 1,
    String audioFormat = 'pcm16',
  }) async {
    try {
      final response = await http
          .post(
            AppConfig.api('/api/Calls/test-pipeline'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'callSessionId': callSessionId,
              'senderUserId': senderUserId,
              'sourceLanguage': sourceLanguage,
              'targetLanguage': targetLanguage,
              'audioBase64': audioBase64,
              'sequence': sequence,
              'audioFormat': audioFormat,
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  // --- Quick Videos (Shorts / Reels) ---
  Future<List<QuickVideoModel>> fetchShorts({String? token, int page = 1}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/videos/shorts?page=$page'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => QuickVideoModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  // --- Full Videos (YouTube Style) ---
  Future<List<FullVideoModel>> fetchFullVideos({String? token, String? category, int page = 1}) async {
    try {
      final uri = AppConfig.api('/api/videos').replace(
        queryParameters: {
          'type': 'Full',
          if (category != null && category.isNotEmpty) 'category': category,
          'page': '$page',
        },
      );
      final response = await http.get(uri, headers: token != null ? {'Authorization': 'Bearer $token'} : {});
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => FullVideoModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<FullVideoModel?> fetchVideoDetails(String videoId, {String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/videos/$videoId'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      );
      if (response.statusCode < 400) {
        return FullVideoModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> createVideoUpload(String token, {
    required String title,
    String? description,
    String videoType = 'Video',
    String category = 'Drama',
    String? videoUrl,
    String? thumbnailUrl,
    String? duration,
    String? privacy,
    String? originalLanguage,
    String? tagsJson,
    String? hashtagsJson,
    String? captionsJson,
    String? channelId,
    String? seriesName,
    int? episodeNumber,
    String? episodeLabel,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/videos'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'title': title,
          'description': description,
          'videoType': videoType,
          'category': category,
          'videoUrl': videoUrl,
          'thumbnailUrl': thumbnailUrl,
          'duration': duration,
          'privacy': privacy,
          'originalLanguage': originalLanguage,
          'tagsJson': tagsJson,
          'hashtagsJson': hashtagsJson,
          'captionsJson': captionsJson,
          'channelId': channelId,
          'seriesName': seriesName,
          'episodeNumber': episodeNumber,
          'episodeLabel': episodeLabel,
        }),
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<bool> uploadVideo(
    String token, {
    required String title,
    String? description,
    String videoType = 'Video',
    String category = 'Drama',
    String? videoUrl,
    String? thumbnailUrl,
    String? duration,
    List<String>? tags,
    String? seriesName,
    int? episodeNumber,
    String? episodeLabel,
  }) async {
    return createVideoUpload(
      token,
      title: title,
      description: description,
      videoType: videoType,
      category: category,
      videoUrl: videoUrl,
      thumbnailUrl: thumbnailUrl,
      duration: duration,
      tagsJson: tags != null ? jsonEncode(tags) : null,
      seriesName: seriesName,
      episodeNumber: episodeNumber,
      episodeLabel: episodeLabel,
    );
  }

  Future<bool> recordWatchProgress(String token, String videoId, int startSec, int durationSec, bool completed) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/videos/progress'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'videoId': videoId,
          'startPositionSeconds': startSec,
          'watchDurationSeconds': durationSec,
          'completed': completed,
        }),
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<List<WatchHistoryItemModel>> fetchWatchHistory(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/videos/history'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => WatchHistoryItemModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> clearWatchHistory(String token) async {
    try {
      final response = await http.delete(
        AppConfig.api('/api/videos/history'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  // --- Creator Channels ---
  Future<List<ChannelModel>> fetchChannels({String? category}) async {
    try {
      final uri = AppConfig.api('/api/channels').replace(
        queryParameters: {if (category != null) 'category': category},
      );
      final response = await http.get(uri);
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => ChannelModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<ChannelModel?> fetchChannelDetails(String channelId, {String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/channels/$channelId'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      );
      if (response.statusCode == 204 || response.body.trim().isEmpty) {
        return null;
      }
      if (response.statusCode < 400) {
        return ChannelModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<ChannelModel?> fetchMyChannel(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/channels/me'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 204 || response.body.trim().isEmpty) {
        return null;
      }
      if (response.statusCode < 400) {
        return ChannelModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<ChannelModel?> createChannel(String token, {
    required String name,
    String? handle,
    String? description,
    String? avatarUrl,
    String? coverPhotoUrl,
    String? category,
    String? websiteUrl,
    String? contactEmail,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/channels'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'handle': handle,
          'description': description,
          'avatarUrl': avatarUrl,
          'coverPhotoUrl': coverPhotoUrl,
          'category': category,
          'websiteUrl': websiteUrl,
          'contactEmail': contactEmail,
        }),
      );
      if (response.statusCode == 204 || response.body.trim().isEmpty) {
        return null;
      }
      if (response.statusCode < 400) {
        return ChannelModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> fetchChannelTab(String channelId, String tab) async {
    try {
      final response = await http.get(AppConfig.api('/api/channels/$channelId/tabs/$tab'));
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  // --- Live Streams ---
  Future<List<LiveStreamModel>> fetchLiveStreams({String status = 'Live'}) async {
    try {
      final uri = AppConfig.api('/api/livestreams').replace(
        queryParameters: {'status': status},
      );
      final response = await http.get(uri);
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => LiveStreamModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<LiveStreamModel?> fetchLiveStreamById(String streamId) async {
    try {
      final response = await http.get(AppConfig.api('/api/livestreams/$streamId'));
      if (response.statusCode < 400) {
        return LiveStreamModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<LiveStreamModel?> startLiveStream(String token, {
    required String title,
    String? description,
    String? category,
    String? thumbnailUrl,
    String? visibility,
    String? speakingLanguage,
    String? channelId,
    bool enableChat = true,
    bool allowComments = true,
    bool saveReplay = true,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/livestreams/start'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'channelId': channelId,
          'title': title,
          'description': description,
          'category': category,
          'thumbnailUrl': thumbnailUrl,
          'visibility': visibility,
          'speakingLanguage': speakingLanguage,
          'enableChat': enableChat,
          'allowComments': allowComments,
          'saveReplay': saveReplay,
        }),
      );
      if (response.statusCode < 400) {
        return LiveStreamModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> endLiveStream(String token, String streamId, {bool publishAsFullVideo = false}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/livestreams/$streamId/end'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'publishAsFullVideo': publishAsFullVideo}),
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<bool> likeLiveStream(String token, String streamId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/livestreams/$streamId/like'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  // --- Search & Hashtags ---
  Future<SearchResultModel?> searchGlobal(String query, {String tab = 'All', String? token}) async {
    try {
      final uri = AppConfig.api('/api/search').replace(
        queryParameters: {'q': query, 'tab': tab},
      );
      final response = await http.get(uri, headers: token != null ? {'Authorization': 'Bearer $token'} : {});
      if (response.statusCode < 400) {
        return SearchResultModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> searchSuggestions(String query) async {
    try {
      final response = await http.get(AppConfig.api('/api/search/suggestions?q=$query'));
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  // --- Social Relations: Follow, Subscribe, Friends, Saved ---
  Future<Map<String, dynamic>?> toggleFollow(String token, String userId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/socialrelations/follow/$userId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<List<Map<String, dynamic>>> fetchFriendRequests(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/socialrelations/friends/requests'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => Map<String, dynamic>.from(x as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchFriendsList(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/socialrelations/friends/list'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => Map<String, dynamic>.from(x as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchFriendSuggestions(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/socialrelations/friends/suggestions'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => Map<String, dynamic>.from(x as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchNearbyFriends(String token, {double? lat, double? lng}) async {
    try {
      final uri = AppConfig.api('/api/socialrelations/friends/nearby');
      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => Map<String, dynamic>.from(x as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchActiveFriends(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/socialrelations/friends/active'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => Map<String, dynamic>.from(x as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> acceptFriendRequest(String token, String senderUserId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/socialrelations/friends/accept/$senderUserId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<bool> rejectFriendRequest(String token, String senderUserId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/socialrelations/friends/reject/$senderUserId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<bool> sendFriendRequest(String token, String targetUserId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/socialrelations/friends/request/$targetUserId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> toggleSubscribe(String token, String channelId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/socialrelations/subscribe/$channelId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<bool> toggleSaveContent(String token, String contentType, String contentId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/socialrelations/saved/$contentType/$contentId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchSavedContent(String token, {String category = 'All'}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/socialrelations/saved?category=$category'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => Map<String, dynamic>.from(x as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  // --- Notifications ---
  Future<Map<String, dynamic>?> fetchNotifications(String token, {String category = 'All', int page = 1}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/notifications?category=$category&page=$page'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<bool> markNotificationAsRead(String token, String notificationId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/notifications/$notificationId/read'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markAllNotificationsRead(String token) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/notifications/read-all'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  // --- Creator Analytics & CreatorHub Leaderboard ---
  Future<CreatorAnalyticsModel?> fetchCreatorAnalytics(String token, {String timeframe = '28d', String? channelId}) async {
    try {
      final uri = AppConfig.api('/api/analytics/creator').replace(
        queryParameters: {
          'timeframe': timeframe,
          if (channelId != null) 'channelId': channelId,
        },
      );
      final response = await http.get(uri, headers: {'Authorization': 'Bearer $token'});
      if (response.statusCode < 400) {
        return CreatorAnalyticsModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<CreatorHubDashboardModel?> fetchCreatorHubDashboard({
    String? token,
    String country = 'Bangladesh',
    String? search,
  }) async {
    try {
      final query = <String, String>{
        'country': country,
        if (search != null && search.isNotEmpty) 'search': search,
      };
      final uri = AppConfig.api('/api/analytics/leaderboard').replace(queryParameters: query);
      final headers = <String, String>{
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final response = await http.get(uri, headers: headers);
      if (response.statusCode < 400) {
        return CreatorHubDashboardModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<SkayHighCreatorDashboardModel?> fetchSkayHighCreatorDashboard(
    String token, {
    String timeframe = '28d',
    String? starsTimeframe,
  }) async {
    try {
      final uri = AppConfig.api('/api/analytics/skayhigh-dashboard').replace(
        queryParameters: {
          'timeframe': timeframe,
          if (starsTimeframe != null) 'starsTimeframe': starsTimeframe,
        },
      );
      final response = await http
          .get(uri, headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 400) {
        return SkayHighCreatorDashboardModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> recordUsageHeartbeat(String token, {required int durationSeconds}) async {
    try {
      final response = await http
          .post(
            AppConfig.api('/api/analytics/usage-heartbeat'),
            headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
            body: jsonEncode({'durationSeconds': durationSeconds}),
          )
          .timeout(const Duration(seconds: 8));
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<StarGiftActivityModel?> recordStarGift(
    String token, {
    String? creatorUserId,
    required String sourceType,
    required int starsCount,
    String? giftName,
    String? giftIcon,
    int giftCount = 1,
    String? liveStreamId,
  }) async {
    try {
      final response = await http
          .post(
            AppConfig.api('/api/analytics/star-gift'),
            headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
            body: jsonEncode({
              if (creatorUserId != null && creatorUserId.isNotEmpty) 'creatorUserId': creatorUserId,
              'sourceType': sourceType,
              'starsCount': starsCount,
              if (giftName != null) 'giftName': giftName,
              if (giftIcon != null) 'giftIcon': giftIcon,
              'giftCount': giftCount,
              if (liveStreamId != null && liveStreamId.isNotEmpty) 'liveStreamId': liveStreamId,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode < 400) {
        return StarGiftActivityModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  // --- Moderation & Reports ---
  Future<bool> submitReport(String token, {
    required String targetType,
    required String targetId,
    required String reason,
    String? details,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/reports'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'targetType': targetType,
          'targetId': targetId,
          'reason': reason,
          'details': details,
        }),
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  // Legacy calls & rooms
  Future<List<Map<String, dynamic>>> incomingCalls(String token) async {
    final response = await http.get(
      AppConfig.api('/api/calls/sessions/incoming'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode >= 400) throw Exception(response.body);
    final list = jsonDecode(response.body) as List<dynamic>;
    return list.map((x) => Map<String, dynamic>.from(x as Map)).toList();
  }

  Future<String> createCall({
    required String token,
    required String startedByUserId,
    required String participantUserId,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final response = await http.post(
      AppConfig.api('/api/calls/sessions'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({
        'startedByUserId': startedByUserId,
        'participantUserId': participantUserId,
        'sourceLanguage': sourceLanguage,
        'targetLanguage': targetLanguage,
      }),
    );
    if (response.statusCode >= 400) throw Exception(response.body);
    return jsonDecode(response.body)['callSessionId'];
  }

  Future<void> endCall(String token, String callSessionId) async {
    await http.post(
      AppConfig.api('/api/calls/sessions/end'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'callSessionId': callSessionId}),
    );
  }

  Future<bool> likeVideo(String videoId, {String? token, bool? unlike}) async {
    try {
      final uri = AppConfig.api('/api/videos/$videoId/like${unlike == true ? "?unlike=true" : ""}');
      final headers = <String, String>{};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      final response = await http.post(uri, headers: headers);
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<VideoCommentModel?> postVideoComment(String videoId, String commentText, String? userId, {String? token}) async {
    try {
      final headers = {'Content-Type': 'application/json'};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      final response = await http.post(
        AppConfig.api('/api/videos/$videoId/comments'),
        headers: headers,
        body: jsonEncode({'commentText': commentText, 'userId': userId}),
      );
      if (response.statusCode < 400) {
        return VideoCommentModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {
      // Return optimistic model
      return VideoCommentModel(id: 'c_${DateTime.now().millisecondsSinceEpoch}', commentText: commentText, createdAt: DateTime.now());
    }
    return null;
  }

  Future<List<FullVideoModel>> fetchVideos({String? category, int page = 1}) async {
    return fetchFullVideos(category: category, page: page);
  }

  Future<List<RoomModel>> fetchRooms(String token) async {
    try {
      final response = await http
          .get(AppConfig.api('/api/rooms'), headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => RoomModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<RoomModel?> createRoom(String token, String name, String roomType) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/rooms'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'roomType': roomType}),
      );
      if (response.statusCode < 400) {
        return RoomModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<List<SpaceModel>> fetchSpaces(String token) async {
    try {
      final response = await http
          .get(AppConfig.api('/api/spaces'), headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => SpaceModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<SpaceModel?> createSpace(String token, String name, String category) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/spaces'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'category': category}),
      );
      if (response.statusCode < 400) {
        return SpaceModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<SpaceModel?> joinSpace(String token, String code) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/spaces/join'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'code': code}),
      );
      if (response.statusCode < 400) {
        return SpaceModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<DashboardSummaryModel?> fetchDashboardSummary(String token) async {
    try {
      final response = await http
          .get(AppConfig.api('/api/dashboard/summary'), headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 400) {
        return DashboardSummaryModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<List<PostModel>> fetchChannelPosts() async {
    return fetchPosts();
  }

  Future<PostModel?> createChannelPost(String token, String content, {String? imageUrl, String? channelId}) async {
    return createPost(token, content: content, imageUrl: imageUrl, channelId: channelId);
  }

  Future<bool> likeChannelPost(String postId, {String? token}) async {
    try {
      final res = await togglePostReaction(token ?? '', postId, 'Like');
      return res != null;
    } catch (_) {
      return false;
    }
  }

  Future<List<LiveChatMessageModel>> fetchLiveStreamChats(String streamId) async {
    try {
      final response = await http.get(AppConfig.api('/api/livestreams/$streamId/chats'));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => LiveChatMessageModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<LiveChatMessageModel?> sendLiveStreamChat(String token, String streamId, String message) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/livestreams/$streamId/chats'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'message': message}),
      );
      if (response.statusCode < 400) {
        return LiveChatMessageModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  // --- Phase 2: Offline Sync, Groups & Meeting Actions ---
  Future<int> syncOfflineMessages(String token, List<Map<String, dynamic>> messages) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/chat/batch-sync'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'messages': messages}),
      );
      if (response.statusCode < 400) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final synced = data['syncedMessages'] as List<dynamic>?;
        return synced?.length ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  Future<bool> updateDeliveryStatus(String token, List<String> messageIds, String status) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/chat/delivery-status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'messageIds': messageIds, 'status': status}),
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<List<ChatGroup>> fetchGroups(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/groups'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => ChatGroup.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<ChatGroup?> createGroup(String token, {
    required String name,
    String? description,
    String? avatarUrl,
    bool isPublic = false,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/groups'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name,
          'description': description,
          'avatarUrl': avatarUrl,
          'isPublic': isPublic,
        }),
      );
      if (response.statusCode < 400) {
        return ChatGroup.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<ChatGroup?> joinGroup(String token, String inviteCode) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/groups/join'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'inviteCode': inviteCode}),
      );
      if (response.statusCode < 400) {
        return ChatGroup.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<List<ChatMessage>> fetchGroupMessages(String token, String groupId) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/groups/$groupId/messages'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => ChatMessage.fromMap(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> sendRoomAction(String token, String roomId, String action, {String? targetUserId}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/rooms/$roomId/action'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'action': action,
          'targetUserId': targetUserId,
        }),
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<List<CameraFilterPreset>> fetchCameraFilters() async {
    try {
      final response = await http.get(AppConfig.api('/api/videos/camera-filters'));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => CameraFilterPreset.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<VideoResolutionModel>> fetchVideoResolutions(String videoId) async {
    try {
      final response = await http.get(AppConfig.api('/api/videos/$videoId/resolutions'));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => VideoResolutionModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, dynamic>?> triggerTranscodePipeline(String videoId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/videos/transcode-pipeline'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'videoId': videoId}),
      );
      if (response.statusCode < 400) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<bool> reportVideo(String token, String videoId, String reason, {String? details}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/videos/$videoId/report'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'reason': reason, 'details': details}),
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  // -------------------------------------------------------------
  // P2P Smart Agent & Secure Escrow API
  // -------------------------------------------------------------
  Future<ExchangeWalletModel?> fetchExchangeWallet({String? token}) async {
    if (token != null && token.startsWith('demo-')) {
      return null;
    }
    try {
      final response = await http.get(
        AppConfig.api('/api/exchange/wallet'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.trim().isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        return ExchangeWalletModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<List<ExchangeAgentModel>> fetchExchangeAgents({String countryCode = 'BD', bool autoMatch = false}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/exchange/agents?countryCode=$countryCode&autoMatch=$autoMatch'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => ExchangeAgentModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<FeePreviewModel?> previewExchangeFee({required double amountUsd, String countryCode = 'BD'}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/exchange/preview'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'amountUSD': amountUsd, 'countryCode': countryCode}),
      );
      if (response.statusCode < 400) {
        return FeePreviewModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<EscrowOrderModel?> createEscrowWithdrawOrder({
    required String token,
    required double amountUsd,
    required String agentCode,
    required String paymentMethod,
    required String recipientAccountNo,
    String? recipientAccountName,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/exchange/orders/withdraw'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'amountUSD': amountUsd,
          'agentCode': agentCode,
          'paymentMethod': paymentMethod,
          'recipientAccountNo': recipientAccountNo,
          'recipientAccountName': recipientAccountName ?? 'Creator',
        }),
      );
      if (response.statusCode < 400) {
        return EscrowOrderModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> confirmEscrowReceived({required String token, required String orderId}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/exchange/orders/$orderId/confirm-receive'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<AdminExchangeDashboardModel?> fetchAdminExchangeDashboard() async {
    try {
      final response = await http.get(
        AppConfig.api('/api/exchange/admin/dashboard'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode < 400) {
        return AdminExchangeDashboardModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<List<EscrowOrderModel>> fetchCreatorEscrowOrders({String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/exchange/orders/my'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => EscrowOrderModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<EscrowOrderMessageModel>> fetchOrderMessages(String orderId) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/exchange/orders/$orderId/messages'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => EscrowOrderMessageModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<EscrowOrderMessageModel?> sendOrderMessage(
    String orderId,
    String message, {
    String senderType = 'Me',
    String senderName = 'Creator',
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/exchange/orders/$orderId/messages'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': message,
          'senderType': senderType,
          'senderName': senderName,
        }),
      );
      if (response.statusCode < 400) {
        return EscrowOrderMessageModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<List<Map<String, dynamic>>> fetchNearbyUsers({double? lat, double? lng}) async {
    try {
      final uri = AppConfig.api('/api/users/nearby');
      final response = await http.get(uri);
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => x as Map<String, dynamic>).toList();
      }
    } catch (_) {}
    return [];
  }

  // ── MeshConnect API ────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchNearbyMeshDevices({String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/mesh/devices'),
        headers: {
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => x as Map<String, dynamic>).toList();
      }
    } catch (e) {
      debugPrint('fetchNearbyMeshDevices error: $e');
    }
    return [];
  }

  Future<bool> rescanMeshDevices({String? token}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/mesh/devices/rescan'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('rescanMeshDevices error: $e');
    }
    return false;
  }

  Future<List<Map<String, dynamic>>> fetchMeshConversations({String? category, String? token}) async {
    try {
      final uri = AppConfig.api('/api/mesh/conversations${category != null ? "?category=$category" : ""}');
      final response = await http.get(
        uri,
        headers: {
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => x as Map<String, dynamic>).toList();
      }
    } catch (e) {
      debugPrint('fetchMeshConversations error: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchMeshMessages(String conversationId, {String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/mesh/conversations/$conversationId/messages'),
        headers: {
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => x as Map<String, dynamic>).toList();
      }
    } catch (e) {
      debugPrint('fetchMeshMessages error: $e');
    }
    return [];
  }

  Future<bool> sendMeshMessage({
    required String conversationId,
    required String senderDeviceId,
    required String senderName,
    required String content,
    bool isEncrypted = true,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/mesh/conversations/$conversationId/messages'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'senderDeviceId': senderDeviceId,
          'senderName': senderName,
          'content': content,
          'isEncrypted': isEncrypted,
        }),
      );
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('sendMeshMessage error: $e');
    }
    return false;
  }

  Future<bool> sendMeshSosAlert({
    required String alertId,
    required String senderDeviceId,
    required String senderName,
    required String emergencyMessage,
    required double latitude,
    required double longitude,
    double altitudeMeters = 12.0,
    String locationAddress = 'Local Mesh Range',
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/mesh/sos'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'alertId': alertId,
          'senderDeviceId': senderDeviceId,
          'senderName': senderName,
          'emergencyMessage': emergencyMessage,
          'latitude': latitude,
          'longitude': longitude,
          'altitudeMeters': altitudeMeters,
          'locationAddress': locationAddress,
        }),
      );
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('sendMeshSosAlert error: $e');
    }
    return false;
  }

  // -------------------------------------------------------------
  // SkayHigh Boost & Wallet Advertising API
  // -------------------------------------------------------------
  static BoostWalletModel? _cachedBoostWallet;
  static final List<BoostCampaignModel> _cachedBoostCampaigns = [];

  Future<BoostWalletModel?> fetchBoostWallet({String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/boost/wallet'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final wallet = BoostWalletModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
        _cachedBoostWallet = wallet;
        return wallet;
      }
    } catch (e) {
      debugPrint('fetchBoostWallet error: $e');
    }
    return _cachedBoostWallet;
  }

  Future<bool> topUpBoostWallet({
    required double amountUsd,
    required String paymentMethod,
    String? referenceId,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/boost/wallet/topup'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'amountUsd': amountUsd,
          'paymentMethod': paymentMethod,
          'referenceId': referenceId,
        }),
      );
      if (response.statusCode >= 400) {
        return false;
      }

      // Refresh wallet state after confirmed server persistence
      final current = await fetchBoostWallet(token: token);
      if (current != null) {
        _cachedBoostWallet = current;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> withdrawBoostWallet({
    required double amountUsd,
    required String withdrawalMethod,
    required String accountNumber,
    String? accountName,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/boost/wallet/withdraw'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'amountUsd': amountUsd,
          'withdrawalMethod': withdrawalMethod,
          'accountNumber': accountNumber,
          'accountName': accountName,
        }),
      );
      if (response.statusCode >= 400) {
        return false;
      }

      final current = await fetchBoostWallet(token: token);
      if (current != null) {
        _cachedBoostWallet = current;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<BoostEstimatesModel?> fetchBoostEstimates({
    double budgetUsd = 5.0,
    int radiusKm = 10,
    int durationDays = 5,
  }) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/boost/estimates?budgetUsd=$budgetUsd&radiusKm=$radiusKm&durationDays=$durationDays'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode < 400) {
        return BoostEstimatesModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    final approxBdt = budgetUsd * 120.0;
    return BoostEstimatesModel(
      budgetUsd: budgetUsd,
      durationDays: durationDays,
      approxBdt: approxBdt,
      minReach: budgetUsd >= 10 ? 5000 : 2000,
      maxReach: budgetUsd >= 10 ? 15000 : 6000,
      audienceSize: radiusKm <= 10 ? 4500 : 12000,
      recommendedRadiusKm: radiusKm,
      note: 'Estimates based on ad competition, content quality, and targeting density.',
    );
  }

  Future<BoostCampaignModel?> createBoostCampaign({
    required String postId,
    required double budgetUsd,
    required int durationDays,
    required String targetLocation,
    required int targetRadiusKm,
    required int targetAgeMin,
    required int targetAgeMax,
    required String targetGender,
    required String targetLanguages,
    String? targetInterests,
    required String paymentMethod,
    String? postTitle,
    String? postImageUrl,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/boost/campaigns'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'postId': postId,
          'postTitle': postTitle,
          'postImageUrl': postImageUrl,
          'budgetUsd': budgetUsd,
          'durationDays': durationDays,
          'targetLocation': targetLocation,
          'targetRadiusKm': targetRadiusKm,
          'targetAgeMin': targetAgeMin,
          'targetAgeMax': targetAgeMax,
          'targetGender': targetGender,
          'targetLanguages': targetLanguages,
          'targetInterests': targetInterests,
          'paymentMethod': paymentMethod,
        }),
      );
      if (response.statusCode < 400) {
        final campaign = BoostCampaignModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
        _cachedBoostCampaigns.insert(0, campaign);
        return campaign;
      }
    } catch (e) {
      debugPrint('createBoostCampaign error: $e');
    }
    return null;
  }

  Future<List<BoostCampaignModel>> fetchUserBoostCampaigns({String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/boost/campaigns'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        final items = list.map((x) => BoostCampaignModel.fromJson(x as Map<String, dynamic>)).toList();
        for (var c in items) {
          if (!_cachedBoostCampaigns.any((x) => x.id == c.id)) {
            _cachedBoostCampaigns.add(c);
          }
        }
        return items;
      }
    } catch (_) {}
    return _cachedBoostCampaigns;
  }

  Future<BoostAnalyticsModel?> fetchBoostAnalytics(String campaignId, {String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/boost/campaigns/$campaignId/analytics'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        return BoostAnalyticsModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('fetchBoostAnalytics error: $e');
    }
    return null;
  }

  Future<bool> checkPostIsBoosted(String postId) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/boost/active-post/$postId'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode < 400) {
        final map = jsonDecode(response.body) as Map<String, dynamic>;
        if (map['isBoosted'] == true) return true;
      }
    } catch (_) {}
    return _cachedBoostCampaigns.any((c) => c.postId == postId && c.campaignStatus == 'Active');
  }

  // In-memory dynamic KYC state cache
  static Map<String, dynamic>? _cachedKycStatus;
  static final Map<String, String> _kycOtpCache = {};

  // --- International KYC System ---
  Future<Map<String, dynamic>?> getKycStatus({String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/kyc/status'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 4));
      if (response.statusCode < 400) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        _cachedKycStatus = data;
        return data;
      }
    } catch (e) {
      debugPrint('getKycStatus error: $e');
    }
    return _cachedKycStatus;
  }

  Future<Map<String, dynamic>?> sendKycOtp(String target, {String targetType = 'Email', String? token}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/kyc/send-otp'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'target': target, 'targetType': targetType}),
      ).timeout(const Duration(seconds: 6));
      if (response.statusCode < 400) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['otpCode'] != null) {
          _kycOtpCache[target] = data['otpCode'].toString();
        }
        return data;
      }
    } catch (_) {}
    return null;
  }

  Future<bool> verifyKycOtp(String target, String otpCode, {String? token}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/kyc/verify-otp'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'target': target, 'otpCode': otpCode}),
      ).timeout(const Duration(seconds: 6));
      if (response.statusCode < 400) {
        return true;
      }
      return false;
    } catch (_) {
      final cached = _kycOtpCache[target];
      return cached != null && cached == otpCode;
    }
  }

  Future<bool> submitKycVerification({
    required String fullName,
    required DateTime dateOfBirth,
    required String gender,
    required String nationality,
    required String documentType,
    String? documentNumber,
    String? documentFrontUrl,
    String? documentBackUrl,
    String? faceSelfieUrl,
    bool hasPasskey = true,
    bool autoVerify = true,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/kyc/submit'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'fullName': fullName,
          'dateOfBirth': dateOfBirth.toIso8601String(),
          'gender': gender,
          'nationality': nationality,
          'documentType': documentType,
          'documentNumber': documentNumber,
          'documentFrontUrl': documentFrontUrl,
          'documentBackUrl': documentBackUrl,
          'faceSelfieUrl': faceSelfieUrl,
          'hasPasskey': hasPasskey,
          'autoVerify': autoVerify,
        }),
      ).timeout(const Duration(seconds: 4));
      if (response.statusCode < 400) {
        _cachedKycStatus = await getKycStatus(token: token);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('submitKycVerification error: $e');
      return false;
    }
  }

  Future<bool> registerPasskey({String? token}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/kyc/register-passkey'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 4));
      if (response.statusCode < 400) {
        if (_cachedKycStatus != null) {
          _cachedKycStatus!['hasPasskey'] = true;
        }
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('registerPasskey error: $e');
      return false;
    }
  }

  // --- Dynamic Stories & Short Notes ---
  Future<List<StoryItemModel>> fetchStories({String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/feed/stories'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => StoryItemModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<StoryItemModel?> createStory({
    required String mediaUrl,
    String? mediaType = 'image',
    String? musicTitle,
    String? musicArtist,
    String? caption,
    int durationSeconds = 5,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/feed/stories'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'mediaUrl': mediaUrl,
          'mediaType': mediaType,
          'musicTitle': musicTitle,
          'musicArtist': musicArtist,
          'caption': caption,
          'durationSeconds': durationSeconds,
        }),
      );
      if (response.statusCode < 400) {
        return StoryItemModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<List<UserNoteModel>> fetchUserNotes({String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/feed/notes'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => UserNoteModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<UserNoteModel?> setUserNote({
    required String noteText,
    String? emojiTag,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/feed/notes'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'noteText': noteText,
          'emojiTag': emojiTag,
        }),
      );
      if (response.statusCode < 400) {
        return UserNoteModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> setBellPreference({
    required String channelId,
    required String bellPreference,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/social/subscribe/$channelId/bell'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'bellPreference': bellPreference}),
      );
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<String> getBellPreference({
    required String channelId,
    String? token,
  }) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/social/subscribe/$channelId/bell'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['bellPreference']?.toString() ?? 'All';
      }
    } catch (_) {}
    return 'All';
  }

  Future<ExchangeWalletModel?> topUpExchangeWallet({
    required double amountUsd,
    String paymentMethod = 'Card',
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/exchange/wallet/topup'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'amountUsd': amountUsd,
          'paymentMethod': paymentMethod,
        }),
      );
      if (response.statusCode < 400) {
        return ExchangeWalletModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<ExchangeWalletModel?> withdrawExchangeWallet({
    required double amountUsd,
    String payoutMethod = 'Bkash',
    String? accountNumber,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/exchange/wallet/withdraw'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'amountUsd': amountUsd,
          'payoutMethod': payoutMethod,
          'accountNumber': accountNumber,
        }),
      );
      if (response.statusCode < 400) {
        return ExchangeWalletModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<ExchangeAgentModel?> fetchAgentProfile(String agentCode, {String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/exchange/agents/$agentCode'),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        return ExchangeAgentModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  // -------------------------------------------------------------
  // SkayHigh Community Group System API (10 to 15 groups per Community)
  // -------------------------------------------------------------
  static final List<CommunitySummaryModel> _cachedCommunities = [];
  static final Map<String, List<CommunityGroupModel>> _cachedCommunityGroups = {};

  Future<List<CommunitySummaryModel>> fetchCommunities({String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/communities'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        final items = list.map((x) => CommunitySummaryModel.fromJson(x as Map<String, dynamic>)).toList();
        _cachedCommunities.clear();
        _cachedCommunities.addAll(items);
        return items;
      }
    } catch (e) {
      debugPrint('fetchCommunities error: $e');
    }
    return List.unmodifiable(_cachedCommunities);
  }

  Future<CommunitySummaryModel?> createCommunity({
    required String name,
    String? description,
    String? coverImageUrl,
    String? iconUrl,
    required int groupLimit,
    String? creatorName,
    String? creatorAvatar,
    String? firstGroupName,
    String? firstGroupDescription,
    bool firstGroupIsPublic = true,
    String? token,
  }) async {
    final sanitizedLimit = groupLimit < 10 ? 10 : (groupLimit > 15 ? 15 : groupLimit);
    try {
      final response = await http.post(
        AppConfig.api('/api/communities'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name,
          'description': description,
          'coverImageUrl': coverImageUrl,
          'iconUrl': iconUrl,
          'groupLimit': sanitizedLimit,
          'creatorName': creatorName,
          'creatorAvatar': creatorAvatar,
          'firstGroupName': firstGroupName,
          'firstGroupDescription': firstGroupDescription,
          'firstGroupIsPublic': firstGroupIsPublic,
        }),
      );
      if (response.statusCode < 400) {
        final created = CommunitySummaryModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
        _cachedCommunities.insert(0, created);
        return created;
      }
    } catch (e) {
      debugPrint('createCommunity error: $e');
    }
    return null;
  }

  Future<CommunityDetailModel?> fetchCommunityDetails(String communityId, {String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/communities/$communityId'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        return CommunityDetailModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('fetchCommunityDetails error: $e');
    }
    return null;
  }

  Future<List<CommunityGroupModel>> fetchCommunityGroups(String communityId, {String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/communities/$communityId/groups'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        final items = list.map((x) => CommunityGroupModel.fromJson(x as Map<String, dynamic>)).toList();
        _cachedCommunityGroups[communityId] = items;
        return items;
      }
    } catch (e) {
      debugPrint('fetchCommunityGroups error: $e');
    }
    return _cachedCommunityGroups[communityId] ?? const [];
  }

  Future<CommunityGroupModel?> addGroupToCommunity({
    required String communityId,
    required String groupName,
    String? description,
    String? iconUrl,
    bool isPublic = true,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/communities/$communityId/groups'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'groupName': groupName,
          'description': description,
          'iconUrl': iconUrl,
          'isPublic': isPublic,
        }),
      );
      if (response.statusCode < 400) {
        final grp = CommunityGroupModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
        _cachedCommunityGroups.putIfAbsent(communityId, () => []).add(grp);
        return grp;
      }
    } catch (e) {
      debugPrint('addGroupToCommunity error: $e');
    }
    return null;
  }

  Future<List<CommunityMemberModel>> fetchCommunityMembers(String communityId, {String? roleFilter, String? token}) async {
    try {
      final query = roleFilter != null ? '?roleFilter=$roleFilter' : '';
      final response = await http.get(
        AppConfig.api('/api/communities/$communityId/members$query'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => CommunityMemberModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('fetchCommunityMembers error: $e');
    }
    return const [];
  }

  Future<bool> toggleCommunityAdmin({
    required String communityId,
    required String userId,
    required bool makeAdmin,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/communities/$communityId/admins/$userId?makeAdmin=$makeAdmin'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('toggleCommunityAdmin error: $e');
    }
    return false;
  }

  Future<List<CommunityAnnouncementModel>> fetchCommunityAnnouncements(String communityId, {String? token}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/communities/$communityId/announcements'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((x) => CommunityAnnouncementModel.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('fetchCommunityAnnouncements error: $e');
    }
    return const [];
  }

  Future<CommunityAnnouncementModel?> postCommunityAnnouncement({
    required String communityId,
    required String content,
    String? title,
    String? imageUrl,
    String? authorName,
    String? authorRole,
    String? token,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/communities/$communityId/announcements'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'content': content,
          'title': title,
          'imageUrl': imageUrl,
          'authorName': authorName,
          'authorRole': authorRole,
        }),
      );
      if (response.statusCode < 400) {
        return CommunityAnnouncementModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // -------------------------------------------------------------
  // Marketplace Persistent API
  // -------------------------------------------------------------
  Future<List<Map<String, dynamic>>> fetchMarketListings({
    String? token,
    String? category,
    String? search,
    String? type,
    String? sellerId,
  }) async {
    try {
      final uri = AppConfig.api('/api/marketplace/listings').replace(
        queryParameters: {
          if (category != null && category.isNotEmpty) 'category': category,
          if (search != null && search.isNotEmpty) 'search': search,
          if (type != null && type.isNotEmpty) 'type': type,
          if (sellerId != null && sellerId.isNotEmpty) 'sellerId': sellerId,
        },
      );
      final response = await http.get(
        uri,
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, dynamic>?> createMarketListing(
    String token, {
    required String title,
    required double price,
    required String category,
    required String type,
    required String condition,
    required String location,
    required String description,
    List<String>? images,
    Map<String, String>? specs,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/marketplace/listings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'title': title,
          'price': price,
          'category': category,
          'type': type,
          'condition': condition,
          'location': location,
          'description': description,
          'images': images ?? [],
          'specs': specs ?? {},
        }),
      ).timeout(const Duration(seconds: 12));
      if (response.statusCode < 400) {
        return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> toggleMarketListingFavorite(String token, String id) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/marketplace/listings/$id/favorite'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteMarketListing(String token, String id) async {
    try {
      final response = await http.delete(
        AppConfig.api('/api/marketplace/listings/$id'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  // -------------------------------------------------------------
  // Admin, Social Relations & User Settings API
  // -------------------------------------------------------------
  Future<Map<String, dynamic>?> fetchAdminDashboard(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/admin/dashboard'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode < 400) {
        return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
      }
      debugPrint('fetchAdminDashboard failed: ${response.statusCode}');
    } catch (e) {
      debugPrint('fetchAdminDashboard error: $e');
    }
    return null;
  }

  Future<bool> resolveAdminReport(
    String token,
    String reportId, {
    String resolution = 'Dismissed',
    String? adminNotes,
    bool takeAction = false,
  }) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/admin/reports/$reportId/resolve'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'resolution': resolution,
          'adminNotes': adminNotes,
          'takeAction': takeAction,
        }),
      ).timeout(const Duration(seconds: 10));
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('resolveAdminReport error: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchBlockedUsers(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/socialrelations/blocked'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (e) {
      debugPrint('fetchBlockedUsers error: $e');
    }
    return const [];
  }

  Future<bool> toggleBlockUser(String token, String targetUserId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/socialrelations/block/$targetUserId'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('toggleBlockUser error: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchFollowers(String token, {String? userId}) async {
    try {
      final uri = AppConfig.api('/api/socialrelations/followers${userId != null ? "?userId=$userId" : ""}');
      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (e) {
      debugPrint('fetchFollowers error: $e');
    }
    return const [];
  }

  Future<List<Map<String, dynamic>>> fetchFollowing(String token, {String? userId}) async {
    try {
      final uri = AppConfig.api('/api/socialrelations/following${userId != null ? "?userId=$userId" : ""}');
      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (e) {
      debugPrint('fetchFollowing error: $e');
    }
    return const [];
  }

  Future<bool> toggleFollowUser(String token, String userId) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/socialrelations/follow/$userId'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('toggleFollowUser error: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchUserSettings(String token) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/users/settings'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode < 400) {
        return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
      }
    } catch (e) {
      debugPrint('fetchUserSettings error: $e');
    }
    return null;
  }

  Future<bool> updateUserSettings(String token, Map<String, dynamic> payload) async {
    try {
      final response = await http.put(
        AppConfig.api('/api/users/settings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 10));
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('updateUserSettings error: $e');
      return false;
    }
  }

  Future<String?> changePassword(String token, String currentPassword, String newPassword) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/users/change-password'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        }),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode < 400) return null;
      return response.body.isNotEmpty ? response.body : 'Failed to update password.';
    } catch (e) {
      debugPrint('changePassword error: $e');
      return 'Network error while updating password.';
    }
  }

  Future<List<Map<String, dynamic>>> fetchActivityLog(String token, {int limit = 30}) async {
    try {
      final response = await http.get(
        AppConfig.api('/api/users/activity-log?limit=$limit'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode < 400) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (e) {
      debugPrint('fetchActivityLog error: $e');
    }
    return const [];
  }

  Future<bool> deactivateAccount(String token, {String? reason}) async {
    try {
      final response = await http.post(
        AppConfig.api('/api/users/deactivate'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'reason': reason}),
      ).timeout(const Duration(seconds: 10));
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('deactivateAccount error: $e');
      return false;
    }
  }

  Future<bool> deleteMyAccount(String token) async {
    try {
      final response = await http.delete(
        AppConfig.api('/api/users/me'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode < 400;
    } catch (e) {
      debugPrint('deleteMyAccount error: $e');
      return false;
    }
  }

  AuthUser _decodeAuth(http.Response response) {

    if (response.statusCode >= 400) throw Exception(response.body);
    return AuthUser.fromJson(jsonDecode(response.body));
  }
}

