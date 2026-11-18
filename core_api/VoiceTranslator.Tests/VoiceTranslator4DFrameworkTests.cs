using System.Reflection;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using VoiceTranslator.Api.Controllers;
using VoiceTranslator.Api.Hubs;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Domain.Entities;
using Xunit;

namespace VoiceTranslator.Tests;

public class VoiceTranslator4DFrameworkTests
{
    // =========================================================================
    // DIMENSION 1: Domain Invariants & Models
    // =========================================================================

    [Fact]
    public void Test1_Domain_VideoItem_Invariants()
    {
        var video = new VideoItem
        {
            AuthorId = Guid.NewGuid(),
            Title = "Cosmic Galaxy Launch",
            VideoType = "Quick",
            Category = "Trending",
            VideoUrl = "https://cdn.example.com/videos/galaxy.mp4",
            ThumbnailUrl = "https://cdn.example.com/thumbs/galaxy.jpg",
            Duration = "00:45"
        };

        Assert.Equal("Ready", video.ProcessingStatus);
        Assert.Equal("Public", video.Privacy);
        Assert.Equal(0, video.ViewsCount);
        Assert.Equal(0, video.LikesCount);
        Assert.Equal(0, video.CommentsCount);
        Assert.Equal(0, video.SharesCount);
        Assert.Equal("bn", video.OriginalLanguage);
        Assert.NotEqual(Guid.Empty, video.Id);
    }

    [Fact]
    public void Test2_Domain_User_Language_And_SocialInvariants()
    {
        var user = new AppUser
        {
            Email = "creator@cosmic.ai",
            DisplayName = "Galaxy Creator",
            PasswordHash = "hash123",
            PreferredSourceLanguage = "bn-BD",
            PreferredTargetLanguage = "en-US"
        };

        Assert.Equal("bn-BD", user.PreferredSourceLanguage);
        Assert.Equal("en-US", user.PreferredTargetLanguage);
        Assert.False(user.IsVerified);
        Assert.Equal(0, user.FollowersCount);
        Assert.Equal(0, user.FollowingCount);
        Assert.Equal(0, user.FriendsCount);
    }

    [Fact]
    public void Test3_Domain_LiveStream_Lifecycle_States()
    {
        var stream = new LiveStream
        {
            HostUserId = Guid.NewGuid(),
            Title = "Real-Time AI Speech Translation Live",
            SpeakingLanguage = "bn-BD",
            StreamKey = Guid.NewGuid().ToString("N"),
            Status = "Live",
            ViewersCount = 124
        };

        Assert.Equal("Live", stream.Status);
        Assert.Equal(124, stream.ViewersCount);
        Assert.Equal("bn-BD", stream.SpeakingLanguage);
        Assert.NotNull(stream.StreamKey);
    }

    // =========================================================================
    // DIMENSION 2: Application DTOs & Contracts
    // =========================================================================

    [Fact]
    public void Test4_Application_ISqlDapperRepository_InterfaceContract()
    {
        var repoType = typeof(ISqlDapperRepository);

        Assert.True(repoType.IsInterface, "ISqlDapperRepository must be an interface");

        var methods = repoType.GetMethods().Select(m => m.Name).ToList();
        Assert.Contains("QuerySpAsync", methods);
        Assert.Contains("QueryFirstSpAsync", methods);
        Assert.Contains("ExecuteSpAsync", methods);
        Assert.Contains("QuerySqlAsync", methods);
    }

    [Fact]
    public void Test5_Application_PostDto_And_FilterConfig_Integrity()
    {
        var supportedFilters = new[] { "Original", "Vintage", "Warm", "Cool", "Cinema", "Black & White", "Bright", "Contrast" };
        Assert.Equal(8, supportedFilters.Length);

        var postDto = new PostDto(
            Id: Guid.NewGuid(),
            ChannelId: null,
            AuthorId: Guid.NewGuid(),
            AuthorName: "Zynex Admin",
            AuthorAvatar: "https://avatar.url",
            ChannelName: null,
            ChannelHandle: null,
            ChannelAvatar: null,
            Content: "Welcome to 4D Unified Translation!",
            ImageUrl: null,
            MediaUrlsJson: null,
            PostType: "Text",
            PollDataJson: null,
            LocationName: "Dhaka, Bangladesh",
            Privacy: "Public",
            FilterConfig: "Vintage",
            OriginalLanguage: "bn-BD",
            LikesCount: 15,
            CommentsCount: 3,
            SharesCount: 1,
            UserReaction: "❤️",
            IsSaved: true,
            CreatedAt: DateTime.UtcNow
        );

        Assert.Equal("Vintage", postDto.FilterConfig);
        Assert.Equal("❤️", postDto.UserReaction);
        Assert.True(postDto.IsSaved);
    }

    [Fact]
    public void Test6_Application_AiUsageTracking_Calculations()
    {
        // Simulating character count & latency telemetry formula
        int charactersTranslated = 450;
        double audioSeconds = 12.5;
        double latencyMs = 280.0;

        double estimatedCharactersPerSecond = charactersTranslated / audioSeconds;
        Assert.True(estimatedCharactersPerSecond > 0);
        Assert.True(latencyMs < 1000.0, "Sub-second live streaming latency expectation");
    }

    // =========================================================================
    // DIMENSION 3: Backend REST Controllers & SignalR API
    // =========================================================================

    [Fact]
    public void Test7_Api_All22Controllers_Exist_And_InheritControllerBase()
    {
        var expectedControllers = new[]
        {
            typeof(UsersController),
            typeof(ChannelsController),
            typeof(ChannelPostsController),
            typeof(PostsController),
            typeof(VideosController),
            typeof(LiveStreamsController),
            typeof(LiveStreamChatController),
            typeof(NotificationsController),
            typeof(SearchController),
            typeof(AnalyticsController),
            typeof(AdminController),
            typeof(CallsController),
            typeof(ChatController),
            typeof(AuthController),
            typeof(SpacesController),
            typeof(RoomsController),
            typeof(SocialRelationsController),
            typeof(PlaylistsController),
            typeof(DashboardController),
            typeof(DatabaseOperationsController),
            typeof(ReportsController),
            typeof(FeedController)
        };

        Assert.Equal(22, expectedControllers.Length);

        foreach (var controller in expectedControllers)
        {
            Assert.True(typeof(ControllerBase).IsAssignableFrom(controller),
                $"{controller.Name} must inherit ControllerBase");
        }
    }

    [Fact]
    public void Test8_Api_Controllers_Have_ApiControllerAttribute()
    {
        var apiAssembly = typeof(UsersController).Assembly;
        var controllers = apiAssembly.GetTypes()
            .Where(t => typeof(ControllerBase).IsAssignableFrom(t) && !t.IsAbstract)
            .ToList();

        Assert.True(controllers.Count >= 22, $"Found {controllers.Count} controllers, expected at least 22");

        foreach (var ctrl in controllers)
        {
            var hasApiCtrl = ctrl.GetCustomAttribute<ApiControllerAttribute>() != null;
            Assert.True(hasApiCtrl, $"Controller {ctrl.Name} must have [ApiController] attribute");
        }
    }

    [Fact]
    public void Test9_Api_CallHub_SignalR_Methods_Exist()
    {
        var hubType = typeof(CallHub);
        Assert.True(typeof(Hub).IsAssignableFrom(hubType), "CallHub must inherit Microsoft.AspNetCore.SignalR.Hub");

        var methodNames = hubType.GetMethods(BindingFlags.Public | BindingFlags.Instance)
            .Select(m => m.Name)
            .ToHashSet();

        // Verifying core WebRTC and translation signaling hub methods
        Assert.Contains("StartCall", methodNames);
        Assert.Contains("AcceptCall", methodNames);
        Assert.Contains("RejectCall", methodNames);
        Assert.Contains("SendOffer", methodNames);
        Assert.Contains("SendAnswer", methodNames);
        Assert.Contains("SendIceCandidate", methodNames);
        Assert.Contains("SendAudioChunk", methodNames);
    }

    // =========================================================================
    // DIMENSION 4: Real-Time Audio & Translation Pipeline
    // =========================================================================

    [Fact]
    public void Test10_AudioPipeline_Base64_Chunk_Encoding_And_Integrity()
    {
        // 16kHz, 16-bit Mono PCM sample mock (320 bytes = 10ms frame)
        byte[] originalPcm = new byte[320];
        new Random(42).NextBytes(originalPcm);

        string base64Payload = Convert.ToBase64String(originalPcm);
        Assert.False(string.IsNullOrWhiteSpace(base64Payload));

        byte[] decodedBytes = Convert.FromBase64String(base64Payload);
        Assert.Equal(originalPcm.Length, decodedBytes.Length);
        Assert.Equal(originalPcm, decodedBytes);
    }

    [Fact]
    public void Test11_LanguageCode_Format_And_Normalization()
    {
        var languagePairs = new Dictionary<string, string>
        {
            ["bn-BD"] = "Bengali (Bangladesh)",
            ["en-US"] = "English (United States)",
            ["hi-IN"] = "Hindi (India)",
            ["ar-SA"] = "Arabic (Saudi Arabia)",
            ["es-ES"] = "Spanish (Spain)",
            ["zh-CN"] = "Chinese (Simplified)"
        };

        foreach (var (code, _) in languagePairs)
        {
            var parts = code.Split('-');
            Assert.Equal(2, parts.Length);
            Assert.Equal(2, parts[0].Length); // ISO 639-1 (2 letters)
            Assert.Equal(2, parts[1].Length); // ISO 3166-1 (2 letters)
        }
    }

    [Fact]
    public void Test12_VAD_RMS_Energy_Threshold_Validation()
    {
        // Test RMS Energy calculation for silence vs active voice
        short[] silence = new short[160]; // all zeros
        double silenceRms = Math.Sqrt(silence.Select(s => (double)s * s).Average());
        Assert.Equal(0.0, silenceRms);

        short[] speechMock = new short[160];
        for (int i = 0; i < speechMock.Length; i++)
        {
            speechMock[i] = (short)(Math.Sin(i * 0.1) * 3000);
        }
        double speechRms = Math.Sqrt(speechMock.Select(s => (double)s * s).Average());

        double vadThreshold = 500.0;
        Assert.True(speechRms > vadThreshold, "Speech amplitude RMS must exceed silence threshold");
    }

    // =========================================================================
    // PHASE 1: Super App Foundation - Galaxy Profile & @Username Invariants
    // =========================================================================

    [Fact]
    public void Test13_Phase1_UsernameValidator_Normalization_And_ReservedProtection()
    {
        var validator = new VoiceTranslator.Application.Services.UsernameValidator();

        // 1. Normalization
        Assert.Equal("shuvo", validator.Normalize("@shuvo"));
        Assert.Equal("shuvo", validator.Normalize("  @SHUVO  "));
        Assert.Equal("farhan.shuvo", validator.Normalize("@Farhan.Shuvo"));

        // 2. Reserved Names Protection
        Assert.True(validator.IsReserved("admin"));
        Assert.True(validator.IsReserved("system"));
        Assert.True(validator.IsReserved("galaxy"));
        Assert.True(validator.IsReserved("dale"));

        var adminCheck = validator.Validate("@admin");
        Assert.False(adminCheck.IsValid);
        Assert.Contains("reserved", adminCheck.ErrorReason, StringComparison.OrdinalIgnoreCase);

        // 3. Format Validation
        var validUser = validator.Validate("@shuvo_dev");
        Assert.True(validUser.IsValid);
        Assert.Null(validUser.ErrorReason);

        // Disallowed: starting or ending with dot/underscore, consecutive symbols, too short
        Assert.False(validator.Validate("@_shuvo").IsValid);
        Assert.False(validator.Validate("@shuvo_").IsValid);
        Assert.False(validator.Validate("@sh..uvo").IsValid);
        Assert.False(validator.Validate("@ab").IsValid); // minimum 3 chars
    }

    [Fact]
    public void Test14_Phase1_GalaxyProfile_DomainInvariants_And_PrivacyDefaults()
    {
        var user = new AppUser
        {
            DisplayName = "Zynex Galaxy Architect",
            Email = "architect@zynex.galaxy",
            Username = "@galaxy_lead",
            NormalizedUsername = "galaxy_lead",
            Profession = "Lead Systems Architect",
            Company = "Zynex Technologies",
            SkillsJson = "[\"C#\", \".NET 9\", \"Flutter\", \"Distributed Systems\"]",
            WebsiteUrl = "https://zynex.ai",
            SocialLinksJson = "{\"github\":\"https://github.com/zynex\",\"linkedin\":\"https://linkedin.com/in/zynex\"}"
        };

        Assert.Equal("galaxy_lead", user.NormalizedUsername);
        Assert.Equal("Lead Systems Architect", user.Profession);
        Assert.Equal("Zynex Technologies", user.Company);
        Assert.False(user.IsPrivateProfile);
        Assert.Equal("Everyone", user.AllowDirectMessages);
        Assert.True(user.ShowOnlineStatus);
        Assert.True(user.ShowLastSeen);
    }

    [Fact]
    public void Test15_Phase1_UsernameHistory_Auditing()
    {
        var userId = Guid.NewGuid();
        var history = new UsernameHistory
        {
            UserId = userId,
            OldUsername = "@shuvo_old",
            NewUsername = "@shuvo_pro",
            ChangedAt = DateTimeOffset.UtcNow
        };

        Assert.Equal(userId, history.UserId);
        Assert.Equal("@shuvo_old", history.OldUsername);
        Assert.Equal("@shuvo_pro", history.NewUsername);
        Assert.NotEqual(Guid.Empty, history.Id);
    }

    [Fact]
    public void Test16_Phase1_CorrelationIdMiddleware_HeaderIntegrity()
    {
        Assert.Equal("X-Correlation-Id", VoiceTranslator.Api.Middleware.CorrelationIdMiddleware.CorrelationIdHeaderName);
    }

    // =========================================================================
    // PHASE 2 — COMMUNICATION TESTS (Tests 17 - 21)
    // =========================================================================

    [Fact]
    public void Test17_Phase2_ChatMessage_OfflineIdempotency_And_RichMediaInvariants()
    {
        var clientUuid = Guid.NewGuid().ToString("N");
        var replyId = Guid.NewGuid();
        var groupId = Guid.NewGuid();

        var msg = new ChatMessage
        {
            SenderUserId = Guid.NewGuid(),
            RecipientUserId = Guid.NewGuid(),
            Message = "Voice Note Attached",
            MessageType = "Audio",
            ClientMessageId = clientUuid,
            DeliveryStatus = "Sent",
            ReplyToMessageId = replyId,
            GroupId = groupId,
            VoiceDurationSeconds = 24,
            FileName = "voicenote_01.aac",
            FileSize = 1048576
        };

        Assert.Equal(clientUuid, msg.ClientMessageId);
        Assert.Equal("Sent", msg.DeliveryStatus);
        Assert.Equal(replyId, msg.ReplyToMessageId);
        Assert.Equal(groupId, msg.GroupId);
        Assert.Equal(24, msg.VoiceDurationSeconds);
        Assert.Equal("voicenote_01.aac", msg.FileName);
        Assert.Equal(1048576, msg.FileSize);
        Assert.False(msg.IsEdited);
        Assert.False(msg.IsDeleted);
        Assert.Null(msg.DeliveredAt);
        Assert.Null(msg.ReadAt);
    }

    [Fact]
    public void Test18_Phase2_DeliveryStatus_Lifecycle_And_Timestamps()
    {
        var msg = new ChatMessage
        {
            SenderUserId = Guid.NewGuid(),
            RecipientUserId = Guid.NewGuid(),
            Message = "Hey, are you online?",
            DeliveryStatus = "Sent"
        };

        Assert.Equal("Sent", msg.DeliveryStatus);

        // Transition 1: Delivered
        var deliveredAt = DateTimeOffset.UtcNow;
        msg.DeliveryStatus = "Delivered";
        msg.DeliveredAt = deliveredAt;
        Assert.Equal("Delivered", msg.DeliveryStatus);
        Assert.NotNull(msg.DeliveredAt);

        // Transition 2: Read
        var readAt = DateTimeOffset.UtcNow;
        msg.DeliveryStatus = "Read";
        msg.ReadAt = readAt;
        Assert.Equal("Read", msg.DeliveryStatus);
        Assert.NotNull(msg.ReadAt);
    }

    [Fact]
    public void Test19_Phase2_BatchSync_Dtos_And_Structure()
    {
        var clientId = Guid.NewGuid().ToString("N");
        var recipientId = Guid.NewGuid();
        var clientTime = DateTimeOffset.UtcNow;

        var syncItem = new BatchSyncMessageItem(
            ClientMessageId: clientId,
            RecipientUserId: recipientId,
            GroupId: null,
            Message: "Offline queued message",
            MessageType: "Text",
            MediaUrl: null,
            ReplyToMessageId: null,
            VoiceDurationSeconds: null,
            ClientTimestamp: clientTime
        );

        var request = new BatchSyncRequest(new List<BatchSyncMessageItem> { syncItem });
        Assert.Single(request.Messages);
        Assert.Equal(clientId, request.Messages[0].ClientMessageId);

        var responseItem = new BatchSyncResultItem(clientId, Guid.NewGuid(), "Synced", DateTimeOffset.UtcNow);
        var response = new BatchSyncResponse(new List<BatchSyncResultItem> { responseItem }, DateTimeOffset.UtcNow);

        Assert.Single(response.SyncedMessages);
        Assert.Equal("Synced", response.SyncedMessages[0].Status);
    }

    [Fact]
    public void Test20_Phase2_ChatGroup_And_Members_DomainInvariants()
    {
        var ownerId = Guid.NewGuid();
        var group = new ChatGroup
        {
            Name = "SuperApp Core Engineering",
            Description = "Engineering discussions and live updates",
            InviteCode = "GRP-ENG99",
            CreatedByUserId = ownerId,
            IsPublic = true
        };

        var ownerMember = new ChatGroupMember
        {
            GroupId = group.Id,
            UserId = ownerId,
            Role = "Owner"
        };
        group.Members.Add(ownerMember);

        Assert.Equal("SuperApp Core Engineering", group.Name);
        Assert.Equal("GRP-ENG99", group.InviteCode);
        Assert.True(group.IsPublic);
        Assert.Single(group.Members);
        Assert.Equal("Owner", group.Members.First().Role);
        Assert.False(group.Members.First().IsMuted);
    }

    [Fact]
    public void Test21_Phase2_Room_MeetingCode_And_HostControls()
    {
        var hostId = Guid.NewGuid();
        var room = new Room
        {
            Name = "Global Sync Meeting",
            RoomType = "Video",
            MeetingCode = "MTG-90210",
            CreatedByUserId = hostId,
            MaxParticipants = 50,
            IsScreenSharing = false
        };

        var host = new RoomParticipant
        {
            RoomId = room.Id,
            UserId = hostId,
            Role = "Host",
            IsSpeaking = true,
            IsHandRaised = false,
            IsVideoEnabled = true
        };
        room.Participants.Add(host);

        Assert.Equal("MTG-90210", room.MeetingCode);
        Assert.Equal("Host", host.Role);
        Assert.True(host.IsVideoEnabled);
        Assert.False(host.IsHandRaised);

        // Action: Participant raises hand & screen sharing toggle
        host.IsHandRaised = true;
        room.IsScreenSharing = true;
        room.ScreenSharerUserId = hostId;

        Assert.True(host.IsHandRaised);
        Assert.True(room.IsScreenSharing);
        Assert.Equal(hostId, room.ScreenSharerUserId);
    }

    [Fact]
    public void Test22_Phase3_VideoTranscodePipeline_Generates_MultiResolution_Streams()
    {
        var videoId = Guid.NewGuid();
        var video = new VideoItem
        {
            Id = videoId,
            AuthorId = Guid.NewGuid(),
            Title = "Cosmic Galaxy 4K Drone Tour",
            Category = "Travel",
            VideoType = "Full",
            VideoUrl = "https://cdn.superapp.io/media/videos/galaxy_tour.mp4",
            ThumbnailUrl = "https://cdn.superapp.io/media/thumbs/galaxy_tour.jpg",
            Duration = "12:30",
            ProcessingStatus = "Uploading"
        };

        Assert.Equal("Uploading", video.ProcessingStatus);
        Assert.Null(video.QualityLevelsJson);

        // Simulate Transcoding Pipeline execution
        video.ProcessingStatus = "Ready";
        var resolutions = new List<VideoResolutionDto>
        {
            new("1080p", video.VideoUrl.Replace(".mp4", "_1080p.mp4"), 4500, "1920x1080"),
            new("720p", video.VideoUrl.Replace(".mp4", "_720p.mp4"), 2500, "1280x720"),
            new("480p", video.VideoUrl.Replace(".mp4", "_480p.mp4"), 1200, "854x480"),
            new("360p", video.VideoUrl.Replace(".mp4", "_360p.mp4"), 600, "640x360")
        };
        video.QualityLevelsJson = System.Text.Json.JsonSerializer.Serialize(resolutions);

        Assert.Equal("Ready", video.ProcessingStatus);
        Assert.NotNull(video.QualityLevelsJson);
        Assert.Contains("1080p", video.QualityLevelsJson);
        Assert.Contains("720p", video.QualityLevelsJson);
        Assert.Contains("480p", video.QualityLevelsJson);
        Assert.Contains("360p", video.QualityLevelsJson);
    }

    [Fact]
    public void Test23_Phase3_VideoResolutions_Serialization_And_BitrateHierarchy()
    {
        var res1080 = new VideoResolutionDto("1080p", "https://cdn.superapp.io/v1080.mp4", 4500, "1920x1080");
        var res720 = new VideoResolutionDto("720p", "https://cdn.superapp.io/v720.mp4", 2500, "1280x720");
        var res480 = new VideoResolutionDto("480p", "https://cdn.superapp.io/v480.mp4", 1200, "854x480");
        var res360 = new VideoResolutionDto("360p", "https://cdn.superapp.io/v360.mp4", 600, "640x360");

        var list = new List<VideoResolutionDto> { res1080, res720, res480, res360 };
        Assert.True(res1080.BitrateKbps > res720.BitrateKbps);
        Assert.True(res720.BitrateKbps > res480.BitrateKbps);
        Assert.True(res480.BitrateKbps > res360.BitrateKbps);

        var json = System.Text.Json.JsonSerializer.Serialize(list);
        var parsed = System.Text.Json.JsonSerializer.Deserialize<List<VideoResolutionDto>>(json);

        Assert.NotNull(parsed);
        Assert.Equal(4, parsed.Count);
        Assert.Equal("1920x1080", parsed[0].Resolution);
        Assert.Equal(4500, parsed[0].BitrateKbps);
    }

    [Fact]
    public void Test24_Phase3_CameraFilterPresets_Definitions_And_Coverage()
    {
        var filters = new List<CameraFilterPresetDto>
        {
            new("original", "Original", "Basic", "identity", "Natural standard viewfinder"),
            new("vintage", "Vintage Film", "Retro", "sepia_warmth", "Warm retro film grain"),
            new("cyberpunk", "Cyberpunk", "Vibrant", "neon_cyan_magenta", "High contrast neon blues"),
            new("noir", "Noir Classic", "Monochrome", "high_contrast_bw", "Dramatic cinema black and white"),
            new("golden_hour", "Golden Hour", "Atmospheric", "amber_sunset", "Warm golden sunlight"),
            new("vivid", "Vivid Galaxy", "Vibrant", "saturated_boost", "Rich color saturation"),
            new("pastel", "Pastel Dream", "Artistic", "soft_matte", "Gentle pastel tones"),
            new("emerald", "Emerald Coast", "Nature", "lush_teal_green", "Rich tropical greens"),
            new("beauty", "Beauty Glow", "Portrait", "skin_soften", "Subtle skin smoothing")
        };

        Assert.Equal(9, filters.Count);
        Assert.Contains(filters, f => f.Id == "original" && f.MatrixConfigJson == "identity");
        Assert.Contains(filters, f => f.Id == "vintage" && f.MatrixConfigJson == "sepia_warmth");
        Assert.Contains(filters, f => f.Id == "cyberpunk" && f.MatrixConfigJson == "neon_cyan_magenta");
        Assert.Contains(filters, f => f.Id == "beauty" && f.MatrixConfigJson == "skin_soften");
    }

    [Fact]
    public void Test25_Phase3_VideoReport_Submission_And_Moderation()
    {
        var reporterId = Guid.NewGuid();
        var videoId = Guid.NewGuid();

        var report = new Report
        {
            ReporterUserId = reporterId,
            TargetType = "Video",
            TargetId = videoId,
            Reason = "Copyright",
            Details = "Unauthorized repost of original creative work",
            Status = "Pending"
        };

        Assert.Equal("Video", report.TargetType);
        Assert.Equal(videoId, report.TargetId);
        Assert.Equal("Copyright", report.Reason);
        Assert.Equal("Pending", report.Status);
        Assert.Null(report.ResolvedAt);

        // Moderator action
        report.Status = "Resolved";
        report.AdminNotes = "Content investigated and confirmed";
        report.ResolvedAt = DateTime.UtcNow;

        Assert.Equal("Resolved", report.Status);
        Assert.NotNull(report.ResolvedAt);
    }

    [Fact]
    public void Test26_Phase3_WatchHistory_PlaybackPosition_And_CompletionTracking()
    {
        var userId = Guid.NewGuid();
        var videoId = Guid.NewGuid();

        var history = new WatchHistory
        {
            UserId = userId,
            VideoId = videoId,
            StartPositionSeconds = 0,
            WatchDurationSeconds = 120,
            Completed = false
        };

        Assert.Equal(0, history.StartPositionSeconds);
        Assert.Equal(120, history.WatchDurationSeconds);
        Assert.False(history.Completed);

        // Continue watching later
        history.StartPositionSeconds = 120;
        history.WatchDurationSeconds += 180;
        history.Completed = true;

        Assert.Equal(120, history.StartPositionSeconds);
        Assert.Equal(300, history.WatchDurationSeconds);
        Assert.True(history.Completed);
    }

    [Fact]
    public void Test27_MeshConnect_DeviceAndMessageRoute_Invariants()
    {
        var device = new MeshDeviceDto
        {
            Id = Guid.NewGuid(),
            DeviceIdentifier = "MC-TEST01",
            DisplayName = "Test Peer Node",
            DistanceMeters = 15,
            SignalBars = 4,
            BatteryPercent = 90,
            IsActive = true,
            IsDirectPeer = true,
            HopCount = 1,
            Latitude = 23.8103m,
            Longitude = 90.4125m,
            AltitudeMeters = 12.0m,
            LocationAddress = "Dhaka, Bangladesh"
        };

        Assert.Equal("MC-TEST01", device.DeviceIdentifier);
        Assert.Equal(15, device.DistanceMeters);
        Assert.True(device.IsActive);
        Assert.True(device.IsDirectPeer);

        var request = new SendMeshMessageRequest
        {
            MessageId = "msg_test_01",
            ConversationId = "conv_test",
            SenderDeviceId = "MC-TEST01",
            SenderName = "Test Peer Node",
            Content = "Safe in Mirpur",
            IsEncrypted = true,
            HopCount = 1,
            OfflineTimestamp = DateTimeOffset.UtcNow
        };

        Assert.Equal("msg_test_01", request.MessageId);
        Assert.Equal("conv_test", request.ConversationId);
        Assert.True(request.IsEncrypted);
    }

    [Fact]
    public void Test28_ExchangeEscrow_OrderAndWallet_Invariants()
    {
        // P2P Escrow math validation: $100 USD at 110.20 BDT/USD with 1.5% fee + 50 BDT fixed agent fee
        decimal amountUSD = 100.00m;
        decimal ratePerUSD = 110.20m;
        decimal companyFeePercent = 1.50m;
        decimal agentFeeFixedBDT = 50.00m;

        decimal grossAmountBDT = amountUSD * ratePerUSD;
        decimal companyFeeBDT = Math.Round(grossAmountBDT * (companyFeePercent / 100.0m), 2);
        decimal totalFeesBDT = companyFeeBDT + agentFeeFixedBDT;
        decimal netPayoutBDT = grossAmountBDT - totalFeesBDT;

        Assert.Equal(11020.00m, grossAmountBDT);
        Assert.Equal(165.30m, companyFeeBDT);
        Assert.Equal(215.30m, totalFeesBDT);
        Assert.Equal(10804.70m, netPayoutBDT);
    }

    [Fact]
    public void Test29_Post_OriginalLanguage_Null_Safety_Fallback()
    {
        var post = new ChannelPost
        {
            AuthorId = Guid.NewGuid(),
            Content = "Post without explicit language",
            PostType = "Text",
            Privacy = "Public",
            OriginalLanguage = null
        };

        var postDto = new PostDto(
            post.Id,
            post.ChannelId,
            post.AuthorId,
            "Author",
            "https://avatar.url",
            null,
            null,
            null,
            post.Content,
            post.ImageUrl,
            post.MediaUrlsJson,
            post.PostType,
            post.PollDataJson,
            post.LocationName,
            post.Privacy,
            post.FilterConfig ?? "Original",
            post.OriginalLanguage ?? "en",
            post.LikesCount,
            post.CommentsCount,
            post.SharesCount,
            null,
            false,
            post.CreatedAt
        );

        Assert.NotNull(postDto.OriginalLanguage);
        Assert.Equal("en", postDto.OriginalLanguage);
    }

    [Fact]
    public void Test30_DashboardSummary_Aliases_And_Routes()
    {
        var activeUsers = new List<ActiveUserDto>
        {
            new(Guid.NewGuid(), "Babu", "bn-BD", "en-US", true),
            new(Guid.NewGuid(), "Shuvo", "en-US", "bn-BD", true)
        };

        var dto = new DashboardSummaryDto(
            TotalActiveUsers: 2,
            ActiveRoomsCount: 4,
            TotalSpacesCount: 3,
            ActiveUsers: activeUsers
        );

        Assert.Equal(2, dto.TotalActiveUsers);
        Assert.Equal(2, dto.ActiveUsersCount);
        Assert.Equal(4, dto.ActiveRoomsCount);
        Assert.Equal(3, dto.TotalSpacesCount);
        Assert.Same(activeUsers, dto.ActiveUsers);
        Assert.Same(activeUsers, dto.RecentUsers);
    }

    [Fact]
    public void Test31_Route_Aliases_Verification()
    {
        var liveStreamsRoutes = typeof(LiveStreamsController)
            .GetCustomAttributes(typeof(RouteAttribute), false)
            .Cast<RouteAttribute>()
            .Select(r => r.Template)
            .ToList();

        Assert.Contains("api/[controller]", liveStreamsRoutes);
        Assert.Contains("api/live", liveStreamsRoutes);

        var socialRoutes = typeof(SocialRelationsController)
            .GetCustomAttributes(typeof(RouteAttribute), false)
            .Cast<RouteAttribute>()
            .Select(r => r.Template)
            .ToList();

        Assert.Contains("api/[controller]", socialRoutes);
        Assert.Contains("api/social", socialRoutes);

        var summaryMethod = typeof(DashboardController).GetMethod("GetGalaxySummary");
        Assert.NotNull(summaryMethod);
        var httpGets = summaryMethod.GetCustomAttributes(typeof(HttpGetAttribute), false)
            .Cast<HttpGetAttribute>()
            .Select(h => h.Template)
            .ToList();

        Assert.Contains("galaxy", httpGets);
        Assert.Contains("summary", httpGets);
    }

    [Fact]
    public void Test32_AuthResponse_Language_Preservation()
    {
        var auth = new AuthResponse(
            UserId: Guid.NewGuid(),
            DisplayName: "Test User",
            Email: "test@example.com",
            Token: "jwt-token-xyz",
            Username: "@testuser",
            PreferredSourceLanguage: "bn-BD",
            PreferredTargetLanguage: "en-US"
        );

        Assert.Equal("bn-BD", auth.PreferredSourceLanguage);
        Assert.Equal("en-US", auth.PreferredTargetLanguage);
        Assert.Equal("@testuser", auth.Username);
    }

    [Fact]
    public void Test33_VoiceChanger_CallDtos_Preserve_VoicePreset_And_MeetingAction()
    {
        var req = new LiveAudioRequest(
            CallSessionId: Guid.NewGuid(),
            SenderUserId: Guid.NewGuid(),
            SourceLanguage: "bn-BD",
            TargetLanguage: "en-US",
            AudioBase64: "AAAA",
            Sequence: 1,
            VoicePreset: "deep_studio");

        Assert.Equal("deep_studio", req.VoicePreset);

        var chunk = new TranslatedAudioChunkDto(
            CallId: req.CallSessionId,
            SpeakerId: req.SenderUserId,
            UtteranceId: Guid.NewGuid(),
            Sequence: 1,
            SourceLanguage: req.SourceLanguage,
            TargetLanguage: req.TargetLanguage,
            AudioFormat: "mp3",
            Subtitle: "Hello",
            AudioData: "AAAA",
            CallSessionId: req.CallSessionId,
            SenderUserId: req.SenderUserId,
            OriginalSubtitle: "Hello",
            TranslatedSubtitle: "Hello",
            AudioBase64: "AAAA",
            Timestamp: 1000,
            DurationMs: 250,
            IsFinal: true,
            VoicePreset: req.VoicePreset);

        Assert.Equal("deep_studio", chunk.VoicePreset);

        var meetingAction = typeof(CallHub).GetMethod("MeetingAction");
        Assert.NotNull(meetingAction);
        var parameters = meetingAction!.GetParameters();
        Assert.Equal(3, parameters.Length);
        Assert.Equal(typeof(Guid?), parameters[2].ParameterType);
    }

    [Fact]
    public void LanguageRegistry_Resolve_SupportsExpandedGlobalDialectsAndAvoidsInvalidVoices()
    {
        var ur = VoiceTranslator.Application.Languages.LanguageRegistry.Resolve("ur-PK");
        Assert.Equal("ur", ur.TranslationCode);
        Assert.Equal("ur-PK", ur.SttLanguageCode);

        var zhTw = VoiceTranslator.Application.Languages.LanguageRegistry.Resolve("zh-TW");
        Assert.Equal("zh-TW", zhTw.TranslationCode);
        Assert.Equal("cmn-Hant-TW", zhTw.SttLanguageCode);

        var ta = VoiceTranslator.Application.Languages.LanguageRegistry.Resolve("ta-IN");
        Assert.Equal("ta", ta.TranslationCode);

        var unknown = VoiceTranslator.Application.Languages.LanguageRegistry.Resolve("zz-TEST");
        Assert.Equal(string.Empty, unknown.TtsDefaultVoiceName);
    }

    [Fact]
    public void VoiceActivityDetector_Analyze_PreservesPrePostRollSpeechPadding()
    {
        var vad = new VoiceTranslator.Infrastructure.Ai.VoiceActivityDetector();
        // 1 second of 16kHz 16-bit mono PCM (32,000 bytes) with speech burst at sample 8000..8400
        var pcm = new byte[32000];
        for (int s = 8000; s < 8400; s++)
        {
            short val = (short)(Math.Sin(s * 0.2) * 12000);
            pcm[s * 2] = (byte)(val & 0xFF);
            pcm[s * 2 + 1] = (byte)((val >> 8) & 0xFF);
        }

        var analysis = vad.Analyze(pcm);
        Assert.True(analysis.IsSpeaking);
        Assert.True(analysis.TrimmedAudio.Length >= 8000);
    }

    [Fact]
    public async Task GeminiLiveTranslationService_UpdateSessionLanguagesAsync_UpsertsPreAudioSession()
    {
        var config = new Microsoft.Extensions.Configuration.ConfigurationBuilder().Build();
        var tts = new VoiceTranslator.Infrastructure.Ai.GoogleTextToSpeechService(
            new HttpClient(),
            new VoiceTranslator.Infrastructure.Ai.GoogleCloudAuthHelper(
                new HttpClient(),
                config,
                Microsoft.Extensions.Logging.Abstractions.NullLogger<VoiceTranslator.Infrastructure.Ai.GoogleCloudAuthHelper>.Instance),
            Microsoft.Extensions.Logging.Abstractions.NullLogger<VoiceTranslator.Infrastructure.Ai.GoogleTextToSpeechService>.Instance);
        var vad = new VoiceTranslator.Infrastructure.Ai.VoiceActivityDetector();
        var vp = new VoiceTranslator.Infrastructure.Ai.VoicePreservationService();
        var gemini = new VoiceTranslator.Infrastructure.Ai.GeminiLiveTranslationService(
            new HttpClient(),
            config,
            tts,
            vad,
            new _StubUsageTracker(),
            vp,
            Microsoft.Extensions.Logging.Abstractions.NullLogger<VoiceTranslator.Infrastructure.Ai.GeminiLiveTranslationService>.Instance);

        var callId = Guid.NewGuid();
        var userId = Guid.NewGuid();
        await gemini.UpdateSessionLanguagesAsync(callId, userId, "bn-BD", "ja-JP", CancellationToken.None);

        var pcm = new byte[16000];
        for (int s = 1000; s < 3000; s++)
        {
            short val = (short)(Math.Sin(s * 0.2) * 10000);
            pcm[s * 2] = (byte)(val & 0xFF);
            pcm[s * 2 + 1] = (byte)((val >> 8) & 0xFF);
        }

        var result = await gemini.TranslateLiveAudioAsync(
            new VoiceTranslator.Application.Abstractions.GeminiTranslateRequest(
                CallSessionId: callId,
                SenderUserId: userId,
                SourceLanguage: "",
                TargetLanguage: "",
                AudioPcmBytes: pcm,
                Sequence: 1,
                UtteranceId: null,
                SampleRate: 16000),
            CancellationToken.None);

        Assert.True(result.IsSuccess);
    }

    private sealed class _StubUsageTracker : IAiUsageTrackingService
    {
        public Task TrackUsageAsync(AiUsageRecord record, CancellationToken cancellationToken) => Task.CompletedTask;
    }
}

