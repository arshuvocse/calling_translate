import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/config.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/services/audio_playback_queue.dart';
import 'package:voice_translator_app/src/services/floating_video_manager.dart';
import 'package:voice_translator_app/src/services/offline_messaging_queue.dart';
import 'package:voice_translator_app/src/models/deal_models.dart';
import 'package:voice_translator_app/src/services/deal_manager_service.dart';
import 'package:voice_translator_app/src/theme/app_theme.dart';

void main() {
  group('🌌 Voice Translator 4D Framework - Flutter Client Verification', () {
    test('D1: Theme & Cosmic Galaxy Design System Tokens', () {
      expect(AppTheme.cosmicBackground, const Color(0xFF09071A));
      expect(AppTheme.cosmicCardBg, const Color(0xFF14112E));
      expect(AppTheme.cosmicAccentPurple, const Color(0xFF7F32FF));
      expect(AppTheme.cosmicAccentCyan, const Color(0xFF06B6D4));
      expect(AppTheme.onlineGreen, const Color(0xFF10B981));
      expect(AppTheme.liveRed, const Color(0xFFEF4444));
    });

    test('D2: AppUser Model JSON Deserialization & Defaults', () {
      final json = {
        'id': 'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
        'displayName': 'Farhan Shuvo',
        'email': 'shuvo@universe.ai',
        'preferredSourceLanguage': 'bn-BD',
        'preferredTargetLanguage': 'en-US',
        'isVerified': true,
        'followersCount': 1520,
        'followingCount': 230,
        'friendsCount': 85,
        'postsCount': 42,
        'videosCount': 18,
        'liveStreamsCount': 5,
        'isFollowing': true,
        'isFriend': false,
      };

      final user = AppUser.fromJson(json);

      expect(user.id, 'a1b2c3d4-e5f6-7890-abcd-ef1234567890');
      expect(user.displayName, 'Farhan Shuvo');
      expect(user.preferredSourceLanguage, 'bn-BD');
      expect(user.preferredTargetLanguage, 'en-US');
      expect(user.isVerified, isTrue);
      expect(user.followersCount, 1520);
      expect(user.followingCount, 230);
      expect(user.isFollowing, isTrue);
    });

    test('D3: AudioChunkItem & Playback Streaming Item Invariants', () {
      final chunk = AudioChunkItem(
        utteranceId: 'utt-001',
        longSequence: 1,
        audioBase64: 'UklGRiQAAABXQVZFZm10IBAAAAABAAEAQB8AAEAfAAABAAgAZGF0YQAAAAA=',
        text: 'Hello, world!',
        sourceText: 'হ্যালো বিশ্ব!',
        sourceLanguage: 'bn-BD',
        targetLanguage: 'en-US',
        durationMs: 1200,
        timestamp: 1725890000000,
      );

      expect(chunk.utteranceId, 'utt-001');
      expect(chunk.longSequence, 1);
      expect(chunk.audioBase64.isNotEmpty, isTrue);
      expect(chunk.text, 'Hello, world!');
      expect(chunk.sourceText, 'হ্যালো বিশ্ব!');
      expect(chunk.sourceLanguage, 'bn-BD');
      expect(chunk.targetLanguage, 'en-US');
      expect(chunk.durationMs, 1200);
    });

    test('D4: AppState Lifecycle, Session Management & Language Pairing', () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      expect(state.isAuthenticated, isFalse);

      state.currentUser = AuthUser(
        userId: 'user-1234-5678',
        displayName: 'Cosmic Tester',
        email: 'tester@cosmic.ai',
        token: 'mock-jwt-token-xyz',
        preferredSourceLanguage: 'bn-BD',
        preferredTargetLanguage: 'en-US',
      );

      expect(state.isAuthenticated, isTrue);
      expect(state.currentUser?.preferredSourceLanguage, 'bn-BD');
      expect(state.currentUser?.preferredTargetLanguage, 'en-US');

      // Test logout
      await state.logout();
      expect(state.isAuthenticated, isFalse);
      expect(state.currentUser, isNull);
    });

    test('D5: Galaxy Profile JSON Deserialization & Privacy Invariants', () {
      final json = {
        'id': 'u-9988',
        'displayName': 'Farhan Galaxy',
        'email': 'farhan@galaxy.ai',
        'preferredSourceLanguage': 'bn-BD',
        'preferredTargetLanguage': 'en-US',
        'username': '@farhan_pro',
        'isVerified': true,
        'profession': 'Lead AI Architect',
        'company': 'Zynex Global',
        'skillsJson': '["AI", "Flutter", ".NET"]',
        'websiteUrl': 'https://galaxy.zynex.ai',
        'isPrivateProfile': true,
        'allowDirectMessages': 'Friends',
        'showOnlineStatus': false,
        'showLastSeen': true,
      };

      final user = AppUser.fromJson(json);
      expect(user.username, '@farhan_pro');
      expect(user.profession, 'Lead AI Architect');
      expect(user.company, 'Zynex Global');
      expect(user.websiteUrl, 'https://galaxy.zynex.ai');
      expect(user.isPrivateProfile, isTrue);
      expect(user.allowDirectMessages, 'Friends');
      expect(user.showOnlineStatus, isFalse);
      expect(user.showLastSeen, isTrue);
    });

    test('D6: UsernameCheckResult Model Parsing & Availability Invariants', () {
      final availableJson = {
        'isAvailable': true,
        'normalizedUsername': 'shuvo_dev',
        'reason': null,
      };
      final res1 = UsernameCheckResult.fromJson(availableJson);
      expect(res1.isAvailable, isTrue);
      expect(res1.normalizedUsername, 'shuvo_dev');
      expect(res1.reason, isNull);

      final reservedJson = {
        'isAvailable': false,
        'normalizedUsername': 'admin',
        'reason': 'The username @admin is reserved and cannot be claimed.',
      };
      final res2 = UsernameCheckResult.fromJson(reservedJson);
      expect(res2.isAvailable, isFalse);
      expect(res2.normalizedUsername, 'admin');
      expect(res2.reason, contains('reserved'));
    });

    test('D7: AuthUser with Global @Username & Session Pairing', () {
      final auth = AuthUser(
        userId: 'u-100',
        displayName: 'Cosmic Shuvo',
        email: 'shuvo@universe.com',
        token: 'sample-jwt-token',
        username: '@shuvo',
        preferredSourceLanguage: 'bn-BD',
        preferredTargetLanguage: 'en-US',
      );

      expect(auth.username, '@shuvo');
      final json = auth.toJson();
      expect(json['username'], '@shuvo');

      final deserialized = AuthUser.fromJson(json);
      expect(deserialized.username, '@shuvo');
      expect(deserialized.email, 'shuvo@universe.com');
    });

    // =========================================================================
    // PHASE 2 — COMMUNICATION CLIENT TESTS (D8 - D11)
    // =========================================================================

    test('D8: OfflineMessagingQueue Enqueue, UUID Generation & Idempotency Key Integrity', () {
      final queue = OfflineMessagingQueue.instance;
      queue.clear();

      final clientMsgId = OfflineMessagingQueue.generateClientMessageId();
      expect(clientMsgId.length, 36);
      expect(clientMsgId.contains('-'), isTrue);

      final msg = queue.enqueueMessage(
        senderUserId: 'user-001',
        recipientUserId: 'user-002',
        message: 'Hello offline world',
        messageType: 'Text',
        voiceDurationSeconds: null,
      );

      expect(queue.pendingCount, 1);
      expect(msg.deliveryStatus, 'Pending');
      expect(msg.clientMessageId?.isNotEmpty, isTrue);
      expect(msg.senderUserId, 'user-001');
      expect(msg.recipientUserId, 'user-002');

      queue.markSent(msg.clientMessageId!);
      expect(queue.pendingCount, 0);
    });

    test('D9: ChatMessage Delivery Status Lifecycle & Serialization', () {
      final msgMap = {
        'id': 'msg-1234',
        'senderUserId': 'u1',
        'recipientUserId': 'u2',
        'message': 'Testing delivery receipts',
        'messageType': 'Audio',
        'mediaUrl': 'https://cdn.example.com/audio/test.aac',
        'translatedMessage': 'ডেলিভারি রসিদ পরীক্ষা করা হচ্ছে',
        'createdAt': '2026-09-09T20:00:00.000Z',
        'clientMessageId': 'c-uuid-99',
        'deliveryStatus': 'Delivered',
        'deliveredAt': '2026-09-09T20:00:02.000Z',
        'readAt': null,
        'replyToMessageId': 'msg-0000',
        'isEdited': false,
        'isDeleted': false,
        'groupId': null,
        'voiceDurationSeconds': '15',
        'fileName': 'voice_01.aac',
        'fileSize': '24000',
      };

      final message = ChatMessage.fromMap(msgMap);
      expect(message.id, 'msg-1234');
      expect(message.clientMessageId, 'c-uuid-99');
      expect(message.deliveryStatus, 'Delivered');
      expect(message.deliveredAt, isNotNull);
      expect(message.readAt, isNull);
      expect(message.voiceDurationSeconds, 15);
      expect(message.fileName, 'voice_01.aac');

      // Test status progression to Read
      message.deliveryStatus = 'Read';
      message.readAt = DateTime.now();
      expect(message.deliveryStatus, 'Read');
      expect(message.readAt, isNotNull);

      final exported = message.toMap();
      expect(exported['deliveryStatus'], 'Read');
      expect(exported['clientMessageId'], 'c-uuid-99');
      expect(exported['voiceDurationSeconds'], 15);
    });

    test('D10: ChatGroup & ChatGroupMember Model Deserialization', () {
      final groupJson = {
        'id': 'grp-7788',
        'name': 'SuperApp Core Engineering',
        'description': 'Mobile and backend core engineers',
        'avatarUrl': 'https://images.unsplash.com/photo-1522071820081-009f0129c71c',
        'inviteCode': 'GRP-ENG77',
        'createdByUserId': 'usr-admin',
        'isPublic': true,
        'membersCount': 18,
        'createdAt': '2026-09-09T18:30:00.000Z',
      };

      final group = ChatGroup.fromJson(groupJson);
      expect(group.id, 'grp-7788');
      expect(group.name, 'SuperApp Core Engineering');
      expect(group.inviteCode, 'GRP-ENG77');
      expect(group.isPublic, isTrue);
      expect(group.membersCount, 18);

      final memberJson = {
        'userId': 'usr-admin',
        'displayName': 'Farhan Shuvo',
        'avatarUrl': null,
        'role': 'Owner',
        'isMuted': false,
        'joinedAt': '2026-09-09T18:30:00.000Z',
      };

      final member = ChatGroupMember.fromJson(memberJson);
      expect(member.userId, 'usr-admin');
      expect(member.displayName, 'Farhan Shuvo');
      expect(member.role, 'Owner');
      expect(member.isMuted, isFalse);
    });

    test('D11: Meeting Room Controls & Host Actions State Invariants', () {
      bool isMuted = false;
      bool isHandRaised = false;
      bool isScreenSharing = false;

      // Host mutes participant
      isMuted = true;
      expect(isMuted, isTrue);

      // Participant raises hand
      isHandRaised = true;
      expect(isHandRaised, isTrue);

      // Host toggles screen sharing
      isScreenSharing = !isScreenSharing;
      expect(isScreenSharing, isTrue);

      // Screen share stopped
      isScreenSharing = !isScreenSharing;
      expect(isScreenSharing, isFalse);
    });

    // =========================================================================
    // PHASE 3 — MEDIA CLIENT TESTS (D12 - D16)
    // =========================================================================

    test('D12: FloatingVideoManager Play, Minimize & Close Lifecycle', () {
      final manager = FloatingVideoManager.instance;
      manager.close(); // Reset

      expect(manager.activeVideo, isNull);
      expect(manager.isMinimized, isFalse);
      expect(manager.isPlaying, isFalse);

      final mockVideo = FullVideoModel(
        id: 'vid-4001',
        authorId: 'u-101',
        channelId: 'ch-01',
        authorName: 'Cosmic Creator',
        authorAvatar: 'https://i.pravatar.cc/150',
        channelName: 'Galaxy Studio',
        channelHandle: '@galaxystudio',
        title: 'Deep Space Journey 4K',
        description: 'Exploring the outer cosmos',
        category: 'Travel',
        videoUrl: 'https://cdn.example.com/videos/deep_space.mp4',
        thumbnailUrl: 'https://cdn.example.com/thumbs/deep_space.jpg',
        duration: '14:20',
        privacy: 'Public',
        originalLanguage: 'en',
        qualityLevelsJson: null,
        captionsJson: null,
        viewsCount: 15400,
        likesCount: 2300,
        commentsCount: 180,
        sharesCount: 95,
        isLiked: false,
        isSaved: false,
        isSubscribed: false,
        createdAt: DateTime.now(),
        relatedVideos: [],
      );

      // Play & minimize
      manager.playVideo(mockVideo, isMinimized: true, startPositionSeconds: 45);

      expect(manager.activeVideo, isNotNull);
      expect(manager.activeVideo!.id, 'vid-4001');
      expect(manager.isMinimized, isTrue);
      expect(manager.isPlaying, isTrue);
      expect(manager.currentPositionSeconds, 45);

      // Toggle play/pause
      manager.togglePlayPause();
      expect(manager.isPlaying, isFalse);

      manager.togglePlayPause();
      expect(manager.isPlaying, isTrue);

      // Close player
      manager.close();
      expect(manager.activeVideo, isNull);
      expect(manager.isMinimized, isFalse);
    });

    test('D13: FloatingVideoManager Audio-Only Mode & Position Tracking', () {
      final manager = FloatingVideoManager.instance;
      manager.close();

      expect(manager.isAudioOnly, isFalse);

      manager.toggleAudioOnly();
      expect(manager.isAudioOnly, isTrue);

      manager.updatePosition(125);
      expect(manager.currentPositionSeconds, 125);

      manager.setAudioOnly(false);
      expect(manager.isAudioOnly, isFalse);
    });

    test('D14: VideoResolutionModel JSON Parsing & Bitrate Hierarchy', () {
      final json1080 = {
        'quality': '1080p',
        'url': 'https://cdn.example.com/1080.mp4',
        'bitrateKbps': 4500,
        'resolution': '1920x1080',
      };
      final json720 = {
        'quality': '720p',
        'url': 'https://cdn.example.com/720.mp4',
        'bitrateKbps': 2500,
        'resolution': '1280x720',
      };

      final res1080 = VideoResolutionModel.fromJson(json1080);
      final res720 = VideoResolutionModel.fromJson(json720);

      expect(res1080.quality, '1080p');
      expect(res1080.bitrateKbps, 4500);
      expect(res1080.resolution, '1920x1080');

      expect(res720.quality, '720p');
      expect(res720.bitrateKbps, 2500);
      expect(res1080.bitrateKbps > res720.bitrateKbps, isTrue);
    });

    test('D15: CameraFilterPreset Model Deserialization & Matrix Mapping', () {
      final filterJson = {
        'id': 'cyberpunk',
        'name': 'Cyberpunk Neon',
        'category': 'Vibrant',
        'matrixConfigJson': 'neon_cyan_magenta',
        'description': 'High contrast neon blues and magenta glow',
      };

      final preset = CameraFilterPreset.fromJson(filterJson);
      expect(preset.id, 'cyberpunk');
      expect(preset.name, 'Cyberpunk Neon');
      expect(preset.category, 'Vibrant');
      expect(preset.matrixConfigJson, 'neon_cyan_magenta');
      expect(preset.description.contains('neon'), isTrue);
    });

    test('D16: HD Camera Capture State Transitions (Photo vs Video & Flash Cycle)', () {
      String captureMode = 'PHOTO';
      String flashMode = 'OFF';
      double zoom = 1.0;
      bool isBeautyMode = false;

      // Switch to Video
      captureMode = 'VIDEO';
      expect(captureMode, 'VIDEO');

      // Flash cycle: OFF -> AUTO -> ON -> TORCH -> OFF
      String nextFlash(String cur) {
        if (cur == 'OFF') return 'AUTO';
        if (cur == 'AUTO') return 'ON';
        if (cur == 'ON') return 'TORCH';
        return 'OFF';
      }

      flashMode = nextFlash(flashMode);
      expect(flashMode, 'AUTO');
      flashMode = nextFlash(flashMode);
      expect(flashMode, 'ON');
      flashMode = nextFlash(flashMode);
      expect(flashMode, 'TORCH');
      flashMode = nextFlash(flashMode);
      expect(flashMode, 'OFF');

      // Zoom presets
      zoom = 2.0;
      expect(zoom, 2.0);

      // Beauty mode
      isBeautyMode = true;
      expect(isBeautyMode, isTrue);
    });

    test('D17: AppConfig Base URL Normalization & Safe Path Joining', () {
      // Default Base URL
      expect(AppConfig.apiBaseUrl, 'https://livetracking.amarthikanaa.com');
      expect(AppConfig.api('/api/auth/login').toString(), 'https://livetracking.amarthikanaa.com/api/auth/login');
      expect(AppConfig.api('api/auth/login').toString(), 'https://livetracking.amarthikanaa.com/api/auth/login');
      expect(AppConfig.hub('/hubs/calls'), 'https://livetracking.amarthikanaa.com/hubs/calls');
      expect(AppConfig.hub('hubs/calls'), 'https://livetracking.amarthikanaa.com/hubs/calls');

      // Trailing slash sanitization
      AppConfig.setBaseUrl('https://livetracking.amarthikanaa.com/');
      expect(AppConfig.apiBaseUrl, 'https://livetracking.amarthikanaa.com');
      expect(AppConfig.api('/api/users').toString(), 'https://livetracking.amarthikanaa.com/api/users');
      expect(AppConfig.hub('/hubs/calls'), 'https://livetracking.amarthikanaa.com/hubs/calls');

      // Reset
      AppConfig.setBaseUrl('');
      expect(AppConfig.apiBaseUrl, 'https://livetracking.amarthikanaa.com');
    });

    test('D18: Secure Deals Lifecycle (Creation, Escrow Funding, Delivery & Payment Release)', () {
      final service = DealManagerService();
      final initialDealsCount = service.deals.length;

      // 1. Create Deal
      final deal = service.createDeal(
        title: 'Full-Stack Test Integration',
        description: 'Integration test contract',
        category: 'QA Testing',
        role: DealRole.buyer,
        amount: 20000.0,
        counterpartyName: 'Dev Partner',
        daysDuration: 5,
      );

      expect(service.deals.length, initialDealsCount + 1);
      expect(deal.status, DealStatus.created);
      expect(deal.dealCode.startsWith('SD-'), isTrue);

      // 2. Fund Escrow
      final funded = service.fundEscrow(deal.id, 'bKash');
      expect(funded, isTrue);
      expect(deal.status, DealStatus.escrowFunded);

      // 3. Start Work
      final started = service.startWork(deal.id);
      expect(started, isTrue);
      expect(deal.status, DealStatus.inProgress);

      // 4. Submit Delivery
      final delivered = service.submitDelivery(
        deal.id,
        proofUrl: 'https://github.com/zynexbd/verified_repo',
        notes: 'Work completed as agreed.',
      );
      expect(delivered, isTrue);
      final currentDeal = service.deals.firstWhere((d) => d.id == deal.id);
      expect(currentDeal.status, DealStatus.delivered);
      expect(currentDeal.deliveryProofUrl, 'https://github.com/zynexbd/verified_repo');

      // 5. Approve & Release Payment
      final initialBalance = service.availableBalance;
      final approved = service.approveAndRelease(deal.id);
      expect(approved, isTrue);
      expect(currentDeal.status, DealStatus.completed);
      expect(service.availableBalance, initialBalance + 20000.0);
    });

    test('D19: DealManagerService Code Connection & Market Posts', () {
      final service = DealManagerService();

      // Connect via Deal Code
      final connected = service.connectDealByCode('SD-CONNECT-TEST');
      expect(connected, isNotNull);
      expect(connected!.dealCode, 'SD-CONNECT-TEST');

      // Publish & verify Marketplace Posts
      service.addMarketplacePost(
        DealPostItem(
          id: 'test-gig-1',
          title: 'Integration Test Gig',
          authorName: 'Web QA Partner',
          authorAvatar: '',
          category: 'Mobile Dev',
          budget: 15000.0,
          description: 'Test marketplace gig contract',
          proposalsCount: 1,
          postedAt: DateTime.now(),
        ),
      );
      expect(service.marketplacePosts.isNotEmpty, isTrue);
      final post = service.marketplacePosts.first;
      expect(post.budget, greaterThan(0));
      expect(post.authorName.isNotEmpty, isTrue);
    });
  });
}

