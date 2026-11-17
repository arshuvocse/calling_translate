using System.Diagnostics;
using System.Text;
using Microsoft.AspNetCore.Http;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging.Abstractions;
using VoiceTranslator.Api.Hubs;
using VoiceTranslator.Api.Services;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Application.Languages;
using VoiceTranslator.Application.Services;
using VoiceTranslator.Domain.Entities;
using VoiceTranslator.Infrastructure.Ai;
using VoiceTranslator.Infrastructure.Persistence;
using Xunit;

namespace VoiceTranslator.Tests;

public class MultiUserCallAndVoiceTranslationTests
{
    private static ApplicationDbContext CreateInMemoryDbContext()
    {
        var options = new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseInMemoryDatabase(databaseName: $"VoiceTranslator_TestDb_{Guid.NewGuid():N}")
            .Options;

        return new ApplicationDbContext(options);
    }

    private static byte[] GenerateSyntheticPcm16(double frequencyHz, int sampleRate = 16000, int durationMs = 250)
    {
        int sampleCount = (sampleRate * durationMs) / 1000;
        byte[] buffer = new byte[sampleCount * 2];
        for (int i = 0; i < sampleCount; i++)
        {
            double t = (double)i / sampleRate;
            double sampleValue = Math.Sin(2.0 * Math.PI * frequencyHz * t) * 0.75;
            short pcmSample = (short)(sampleValue * 32767.0);
            BitConverter.GetBytes(pcmSample).CopyTo(buffer, i * 2);
        }
        return buffer;
    }

    // =========================================================================
    // 1. MULTI-USER AUDIO CALL TESTS
    // =========================================================================

    [Fact]
    public async Task MultiUser_AudioCall_FullLifecycle_Ringing_Accept_Translate_End()
    {
        await using var db = CreateInMemoryDbContext();

        var callerId = Guid.NewGuid();
        var calleeId = Guid.NewGuid();

        var caller = new AppUser
        {
            Id = callerId,
            DisplayName = "Rahim Caller",
            Email = "rahim@example.com",
            PreferredSourceLanguage = "bn-BD",
            PreferredTargetLanguage = "en-US"
        };
        var callee = new AppUser
        {
            Id = calleeId,
            DisplayName = "John Callee",
            Email = "john@example.com",
            PreferredSourceLanguage = "en-US",
            PreferredTargetLanguage = "bn-BD"
        };

        db.Users.AddRange(caller, callee);
        await db.SaveChangesAsync();

        // 1. Start Audio Call Session
        var callSession = new CallSession
        {
            StartedByUserId = callerId,
            Status = "ringing",
            Participants =
            [
                new CallParticipant
                {
                    UserId = callerId,
                    SourceLanguage = "bn-BD",
                    TargetLanguage = "en-US"
                },
                new CallParticipant
                {
                    UserId = calleeId,
                    SourceLanguage = "en-US",
                    TargetLanguage = "bn-BD"
                }
            ]
        };

        db.CallSessions.Add(callSession);
        await db.SaveChangesAsync();

        Assert.Equal("ringing", callSession.Status);
        Assert.Equal(2, callSession.Participants.Count);

        // 2. Callee Accepts Call -> State changes to "live"
        callSession.Status = "live";
        await db.SaveChangesAsync();

        var liveSession = await db.CallSessions
            .Include(c => c.Participants)
            .FirstOrDefaultAsync(c => c.Id == callSession.Id);

        Assert.NotNull(liveSession);
        Assert.Equal("live", liveSession!.Status);

        // 3. Audio Chunk Processing with Translation and Voice Preset
        var pcmBytes = GenerateSyntheticPcm16(120.0, 16000, 300); // 120Hz male voice
        var base64Audio = Convert.ToBase64String(pcmBytes);

        var voicePreservation = new VoicePreservationService();
        var vadDetector = new VoiceActivityDetector();
        var mockTts = new MockTextToSpeechService();
        var mockTrans = new MockTranslationService();
        var usageTracker = new AiUsageTrackingService(NullLogger<AiUsageTrackingService>.Instance);
        var inMemoryConfig = new ConfigurationBuilder().Build();

        var geminiService = new GeminiLiveTranslationService(
            new HttpClient(),
            inMemoryConfig,
            mockTts,
            vadDetector,
            usageTracker,
            voicePreservation,
            NullLogger<GeminiLiveTranslationService>.Instance);

        var processor = new LiveTranslationProcessor(
            db,
            geminiService,
            mockTrans,
            mockTts,
            voicePreservation,
            vadDetector,
            NullLogger<LiveTranslationProcessor>.Instance);

        var utteranceId = Guid.NewGuid();
        var request = new LiveAudioRequest(
            CallSessionId: callSession.Id,
            SenderUserId: callerId,
            SourceLanguage: "bn-BD",
            TargetLanguage: "en-US",
            AudioBase64: base64Audio,
            Sequence: 1,
            VoicePreset: "deep_studio",
            UtteranceId: utteranceId);

        var response = await processor.ProcessAsync(request, CancellationToken.None);

        Assert.NotNull(response);
        Assert.Equal(callSession.Id, response.CallSessionId);
        Assert.Equal(1, response.Sequence);
        Assert.Equal(utteranceId, response.UtteranceId);
        Assert.False(string.IsNullOrWhiteSpace(response.TranslatedText));
        Assert.False(string.IsNullOrWhiteSpace(response.TranslatedAudioBase64));
        Assert.Equal("deep_studio", response.VoiceProfileUsed);

        // Verify translation log persistence
        var log = await db.TranslationLogs.FirstOrDefaultAsync(l => l.CallSessionId == callSession.Id);
        Assert.NotNull(log);
        Assert.Equal(callerId, log!.SenderUserId);
        Assert.Equal("bn-BD", log.SourceLanguage);
        Assert.Equal("en-US", log.TargetLanguage);

        // 4. End Call Session
        callSession.Status = "ended";
        callSession.EndedAt = DateTimeOffset.UtcNow;
        foreach (var p in callSession.Participants)
        {
            p.LeftAt = DateTimeOffset.UtcNow;
        }
        await db.SaveChangesAsync();

        var endedSession = await db.CallSessions.FirstOrDefaultAsync(c => c.Id == callSession.Id);
        Assert.Equal("ended", endedSession!.Status);
        Assert.NotNull(endedSession.EndedAt);
    }

    // =========================================================================
    // 2. MULTI-USER VIDEO CALL & ROOM CONFERENCING TESTS
    // =========================================================================

    [Fact]
    public async Task MultiUser_VideoCall_WebRtc_Signaling_And_RoomConference()
    {
        await using var db = CreateInMemoryDbContext();

        var user1Id = Guid.NewGuid(); // Host (Bengali)
        var user2Id = Guid.NewGuid(); // Participant 1 (English)
        var user3Id = Guid.NewGuid(); // Participant 2 (Spanish)

        db.Users.AddRange(
            new AppUser { Id = user1Id, DisplayName = "Host Fatima", Email = "fatima@example.com", PreferredSourceLanguage = "bn-BD" },
            new AppUser { Id = user2Id, DisplayName = "Alex Guest", Email = "alex@example.com", PreferredSourceLanguage = "en-US" },
            new AppUser { Id = user3Id, DisplayName = "Carlos Guest", Email = "carlos@example.com", PreferredSourceLanguage = "es-ES" }
        );
        await db.SaveChangesAsync();

        // 1. Create Multi-Party Video Room
        var room = new Room
        {
            Name = "Global Video Summit",
            RoomType = "Video",
            CreatedByUserId = user1Id,
            MeetingCode = "MTG-GALAXY",
            Status = "Active",
            MaxParticipants = 25
        };

        // Host joins
        room.Participants.Add(new RoomParticipant
        {
            UserId = user1Id,
            Role = "Host",
            IsSpeaking = true,
            IsVideoEnabled = true,
            IsMuted = false
        });

        // User 2 joins
        room.Participants.Add(new RoomParticipant
        {
            UserId = user2Id,
            Role = "Participant",
            IsSpeaking = false,
            IsVideoEnabled = true,
            IsMuted = false
        });

        // User 3 joins
        room.Participants.Add(new RoomParticipant
        {
            UserId = user3Id,
            Role = "Participant",
            IsSpeaking = false,
            IsVideoEnabled = true,
            IsMuted = false
        });

        db.Rooms.Add(room);
        await db.SaveChangesAsync();

        Assert.Equal(3, room.Participants.Count);
        Assert.Equal("Video", room.RoomType);
        Assert.Equal("MTG-GALAXY", room.MeetingCode);

        // 2. WebRTC Signaling Relays Verification
        var offer = new WebRtcSignalMessage(room.Id, "offer", "v=0\r\no=host 1234 5678 IN IP4 127.0.0.1\r\ns=video-session");
        var answer = new WebRtcSignalMessage(room.Id, "answer", "v=0\r\no=peer 5678 1234 IN IP4 127.0.0.1\r\ns=video-session");
        var iceCandidate = new IceCandidateSignalMessage(room.Id, "candidate:1 1 UDP 2130706431 192.168.1.100 50000 typ host", "video", 0);

        Assert.Equal(room.Id, offer.CallSessionId);
        Assert.Equal("offer", offer.Type);
        Assert.Equal("answer", answer.Type);
        Assert.Equal("video", iceCandidate.SdpMid);

        // 3. Screen Sharing & Moderation Controls
        room.IsScreenSharing = true;
        room.ScreenSharerUserId = user1Id;

        // Host mutes user 2
        var user2Participant = room.Participants.First(p => p.UserId == user2Id);
        user2Participant.IsMuted = true;

        // User 3 raises hand
        var user3Participant = room.Participants.First(p => p.UserId == user3Id);
        user3Participant.IsHandRaised = true;

        await db.SaveChangesAsync();

        var updatedRoom = await db.Rooms.Include(r => r.Participants).FirstAsync(r => r.Id == room.Id);
        Assert.True(updatedRoom.IsScreenSharing);
        Assert.Equal(user1Id, updatedRoom.ScreenSharerUserId);
        Assert.True(updatedRoom.Participants.First(p => p.UserId == user2Id).IsMuted);
        Assert.True(updatedRoom.Participants.First(p => p.UserId == user3Id).IsHandRaised);
    }

    // =========================================================================
    // 3. REAL VOICE CHANGE & PRESERVATION TESTS
    // =========================================================================

    [Theory]
    [InlineData("deep_studio", "onyx", "male", 0.82, 0.94)]
    [InlineData("warm_clear", "nova", "female", 1.15, 1.03)]
    [InlineData("bright_high", "shimmer", "female", 1.35, 1.12)]
    [InlineData("robotic_ai", "alloy", "neutral", 0.90, 0.98)]
    [InlineData("broadcast_pro", "echo", "male", 0.95, 1.0)]
    [InlineData("galaxy_echo", "fable", "neutral", 0.92, 0.96)]
    public void RealVoiceChange_Preset_Resolution_Matches_Acoustic_Parameters(
        string preset, string expectedVoice, string expectedGender, double expectedPitch, double expectedSpeed)
    {
        var service = new VoicePreservationService();
        byte[] dummyPcm = new byte[320];

        var profile = service.ResolveVoiceProfile(dummyPcm, "en-US", preset);

        Assert.Equal(expectedVoice, profile.VoiceId);
        Assert.Equal(expectedGender, profile.Gender);
        Assert.Equal(expectedPitch, profile.PitchModifier, 2);
        Assert.Equal(expectedSpeed, profile.SpeedModifier, 2);
    }

    [Fact]
    public void VoicePreservation_Estimates_Fundamental_Frequency_For_Male_And_Female()
    {
        var service = new VoicePreservationService();

        // 120 Hz sine wave = Male voice pitch range (85Hz - 165Hz)
        var malePcm = GenerateSyntheticPcm16(120.0, 16000, 250);
        var maleProfile = service.ResolveVoiceProfile(malePcm, "en-US", "natural");

        Assert.Equal("male", maleProfile.Gender);
        Assert.True(maleProfile.VoiceId == "onyx" || maleProfile.VoiceId == "echo");

        // 220 Hz sine wave = Female voice pitch range (165Hz - 280Hz)
        var femalePcm = GenerateSyntheticPcm16(220.0, 16000, 250);
        var femaleProfile = service.ResolveVoiceProfile(femalePcm, "en-US", "natural");

        Assert.Equal("female", femaleProfile.Gender);
        Assert.True(femaleProfile.VoiceId == "nova" || femaleProfile.VoiceId == "shimmer");
    }

    // =========================================================================
    // 4. MULTI-LANGUAGE REAL-TIME TRANSLATION PIPELINE TESTS
    // =========================================================================

    [Theory]
    [InlineData("bn-BD", "en-US", "deep_studio")]
    [InlineData("en-US", "bn-BD", "warm_clear")]
    [InlineData("bn-BD", "es-ES", "bright_high")]
    [InlineData("bn-BD", "ar-SA", "robotic_ai")]
    public async Task MultiLanguage_SpeechTranslation_Pipeline_Processes_Cleanly(
        string sourceLang, string targetLang, string voicePreset)
    {
        await using var db = CreateInMemoryDbContext();

        var callId = Guid.NewGuid();
        var userId = Guid.NewGuid();

        var voicePreservation = new VoicePreservationService();
        var vadDetector = new VoiceActivityDetector();
        var mockTts = new MockTextToSpeechService();
        var mockTrans = new MockTranslationService();
        var usageTracker = new AiUsageTrackingService(NullLogger<AiUsageTrackingService>.Instance);
        var config = new ConfigurationBuilder().Build();

        var gemini = new GeminiLiveTranslationService(
            new HttpClient(),
            config,
            mockTts,
            vadDetector,
            usageTracker,
            voicePreservation,
            NullLogger<GeminiLiveTranslationService>.Instance);

        var processor = new LiveTranslationProcessor(
            db,
            gemini,
            mockTrans,
            mockTts,
            voicePreservation,
            vadDetector,
            NullLogger<LiveTranslationProcessor>.Instance);

        var audio = GenerateSyntheticPcm16(180.0, 16000, 300);
        var req = new LiveAudioRequest(
            CallSessionId: callId,
            SenderUserId: userId,
            SourceLanguage: sourceLang,
            TargetLanguage: targetLang,
            AudioBase64: Convert.ToBase64String(audio),
            Sequence: 10,
            VoicePreset: voicePreset);

        var res = await processor.ProcessAsync(req, CancellationToken.None);

        Assert.True(res.IsSpeaking);
        Assert.False(string.IsNullOrWhiteSpace(res.TranslatedText));
        Assert.False(string.IsNullOrWhiteSpace(res.TranslatedAudioBase64));
        Assert.Equal(voicePreset, res.VoiceProfileUsed);
        Assert.Equal(10, res.Sequence);
    }

    [Fact]
    public async Task GoogleTtsFallback_SetsIsFallbackTone_And_SyntheticWavAudioFormat()
    {
        await using var db = CreateInMemoryDbContext();
        var config = new ConfigurationBuilder().Build();
        var authHelper = new GoogleCloudAuthHelper(new HttpClient(), config, NullLogger<GoogleCloudAuthHelper>.Instance);
        var googleTts = new GoogleTextToSpeechService(
            new HttpClient(),
            authHelper,
            NullLogger<GoogleTextToSpeechService>.Instance);
        var voicePreservation = new VoicePreservationService();
        var vadDetector = new VoiceActivityDetector();
        var usageTracker = new AiUsageTrackingService(NullLogger<AiUsageTrackingService>.Instance);

        var ttsResult = await googleTts.SynthesizeAsync(
            "Hello, this is a long translated sentence over eighteen chars",
            "en-US",
            new VoiceOptions(),
            CancellationToken.None);

        Assert.True(ttsResult.IsFallbackTone);
        Assert.NotEmpty(ttsResult.AudioBytes);

        var gemini = new GeminiLiveTranslationService(
            new HttpClient(),
            config,
            googleTts,
            vadDetector,
            usageTracker,
            voicePreservation,
            NullLogger<GeminiLiveTranslationService>.Instance);

        var processor = new LiveTranslationProcessor(
            db,
            gemini,
            new MockTranslationService(),
            googleTts,
            voicePreservation,
            vadDetector,
            NullLogger<LiveTranslationProcessor>.Instance);

        var audio = GenerateSyntheticPcm16(180.0, 16000, 300);
        var res = await processor.ProcessAsync(
            new LiveAudioRequest(Guid.NewGuid(), Guid.NewGuid(), "bn-BD", "en-US", Convert.ToBase64String(audio), 1),
            CancellationToken.None);

        Assert.Equal("synthetic-wav", res.AudioFormat);
        Assert.False(string.IsNullOrWhiteSpace(res.TranslatedAudioBase64));
    }

    [Fact]
    public void InlineMediaSanitizer_StripsLargeBase64MediaAndDecodesCorrectly()
    {
        var postId = Guid.NewGuid();
        var httpContext = new DefaultHttpContext();
        httpContext.Request.Scheme = "https";
        httpContext.Request.Host = new HostString("livetracking.amarthikanaa.com");

        var largePayload = new string('A', 6000);
        var dataUri = $"data:image/jpeg;base64,{largePayload}";
        var sanitizedImage = InlineMediaSanitizer.SanitizePostImageUrl(httpContext.Request, postId, dataUri);
        Assert.Equal($"https://livetracking.amarthikanaa.com/api/posts/{postId}/media/image", sanitizedImage);

        var mediaJson = $"[\"data:video/mp4;base64,{largePayload}\",\"https://cdn.example.com/ok.jpg\"]";
        var sanitizedMedia = InlineMediaSanitizer.SanitizePostMediaUrlsJson(httpContext.Request, postId, mediaJson);
        Assert.Contains($"/api/posts/{postId}/media/0", sanitizedMedia);
        Assert.Contains("https://cdn.example.com/ok.jpg", sanitizedMedia);

        var realBytes = Encoding.UTF8.GetBytes("hello-media-bytes");
        var validUri = $"data:video/mp4;base64,{Convert.ToBase64String(realBytes)}";
        Assert.True(InlineMediaSanitizer.TryDecodeDataUri(validUri, out var decoded, out var contentType));
        Assert.Equal("video/mp4", contentType);
        Assert.Equal(realBytes, decoded);
    }
}
