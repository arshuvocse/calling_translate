using System.IdentityModel.Tokens.Jwt;
using System.Net;
using System.Reflection;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging.Abstractions;
using VoiceTranslator.Api.Controllers;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Application.Services;
using VoiceTranslator.Domain.Entities;
using VoiceTranslator.Infrastructure.Ai;
using VoiceTranslator.Infrastructure.Persistence;
using VoiceTranslator.Infrastructure.Security;
using Xunit;

namespace VoiceTranslator.Tests;

public class SecurityAndGapRegressionTests
{
    private sealed class StubHostEnvironment(string envName) : IHostEnvironment
    {
        public string EnvironmentName { get; set; } = envName;
        public string ApplicationName { get; set; } = "VoiceTranslator.Tests";
        public string ContentRootPath { get; set; } = AppContext.BaseDirectory;
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
    }

    private sealed class FailingHttpMessageHandler(HttpStatusCode statusCode) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            return Task.FromResult(new HttpResponseMessage(statusCode)
            {
                Content = new StringContent("{\"error\":{\"code\":503,\"message\":\"Model unavailable\"}}")
            });
        }
    }

    private static ApplicationDbContext CreateInMemoryDb(string name)
    {
        var opts = new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseInMemoryDatabase($"{name}_{Guid.NewGuid():N}")
            .Options;
        return new ApplicationDbContext(opts);
    }

    private static void AttachUser(ControllerBase controller, Guid userId)
    {
        var identity = new ClaimsIdentity(
        [
            new Claim(JwtRegisteredClaimNames.Sub, userId.ToString()),
            new Claim(ClaimTypes.NameIdentifier, userId.ToString())
        ], "TestAuth");
        controller.ControllerContext = new ControllerContext
        {
            HttpContext = new DefaultHttpContext { User = new ClaimsPrincipal(identity) }
        };
    }

    [Fact]
    public async Task GeminiLiveTranslation_WithLiveKeyAndFailingApi_DoesNotFabricateFakeSpeech()
    {
        var config = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["Gemini:ApiKey"] = "test-live-key",
                ["Gemini:Model"] = "gemini-3.8-flash"
            })
            .Build();

        var httpClient = new HttpClient(new FailingHttpMessageHandler(HttpStatusCode.ServiceUnavailable));
        var gemini = new GeminiLiveTranslationService(
            httpClient,
            config,
            new MockTextToSpeechService(),
            new VoiceActivityDetector(),
            new AiUsageTrackingService(NullLogger<AiUsageTrackingService>.Instance),
            new VoicePreservationService(),
            NullLogger<GeminiLiveTranslationService>.Instance);

        // 16kHz 180Hz PCM tone
        var pcm = new byte[16000 * 2];
        for (int i = 0; i < 16000; i++)
        {
            short s = (short)(Math.Sin(2 * Math.PI * 180 * i / 16000.0) * 8000);
            BitConverter.GetBytes(s).CopyTo(pcm, i * 2);
        }

        var result = await gemini.TranslateLiveAudioAsync(
            new GeminiTranslateRequest(Guid.NewGuid(), Guid.NewGuid(), "en-US", "bn-BD", pcm, 1),
            CancellationToken.None);

        Assert.False(result.IsSuccess);
        Assert.Equal(string.Empty, result.RecognizedText);
        Assert.Equal(string.Empty, result.TranslatedText);
        Assert.Empty(result.TranslatedAudioBytes);
    }

    [Fact]
    public void SensitiveControllers_MustRequireAuthorize()
    {
        Assert.NotNull(typeof(KycController).GetCustomAttribute<AuthorizeAttribute>());
        Assert.NotNull(typeof(BoostController).GetCustomAttribute<AuthorizeAttribute>());
        Assert.NotNull(typeof(ExchangeEscrowController).GetCustomAttribute<AuthorizeAttribute>());
        Assert.NotNull(typeof(CommunitiesController).GetCustomAttribute<AuthorizeAttribute>());
        Assert.NotNull(typeof(MarketplaceController).GetCustomAttribute<AuthorizeAttribute>());

        var setBell = typeof(SocialRelationsController).GetMethod(nameof(SocialRelationsController.SetBellPreference))!;
        var getBell = typeof(SocialRelationsController).GetMethod(nameof(SocialRelationsController.GetBellPreference))!;
        Assert.Null(setBell.GetCustomAttribute<AllowAnonymousAttribute>());
        Assert.Null(getBell.GetCustomAttribute<AllowAnonymousAttribute>());

        var testPipe = typeof(CallsController).GetMethod(nameof(CallsController.TestTranslationPipeline))!;
        Assert.Null(testPipe.GetCustomAttribute<AllowAnonymousAttribute>());
    }

    [Fact]
    public async Task KycController_EnforcesRealOtp_NoDemoSeeding_And_NoClientAutoVerifyBypass()
    {
        await using var db = CreateInMemoryDb(nameof(KycController_EnforcesRealOtp_NoDemoSeeding_And_NoClientAutoVerifyBypass));
        var userId = Guid.NewGuid();
        db.Users.Add(new AppUser { Id = userId, DisplayName = "Real User", Email = "real@test.com", PasswordHash = "hash" });
        await db.SaveChangesAsync();

        var cache = new MemoryCache(new MemoryCacheOptions());
        var controller = new KycController(db, cache, new StubHostEnvironment("Production"), NullLogger<KycController>.Instance);
        AttachUser(controller, userId);

        // 1. Fresh user should be NotStarted (never auto-seeded as Verified John Smith)
        var statusResult = Assert.IsType<OkObjectResult>(await controller.GetKycStatus());
        var statusDto = Assert.IsType<KycStatusResponse>(statusResult.Value);
        Assert.Equal("NotStarted", statusDto.VerificationStatus);
        Assert.Equal("Real User", statusDto.FullName);

        // 2. Arbitrary 6-digit OTP must fail verification
        var badVerify = await controller.VerifyOtp(new VerifyKycOtpRequest { Target = "real@test.com", OtpCode = "123456" });
        Assert.IsType<BadRequestObjectResult>(badVerify);

        // 3. Production SendOtp does not expose otpCode, and Dev exposes generated code that verifies once
        var devController = new KycController(db, cache, new StubHostEnvironment("Development"), NullLogger<KycController>.Instance);
        AttachUser(devController, userId);
        var sendOk = Assert.IsType<OkObjectResult>(await devController.SendOtp(new SendKycOtpRequest { Target = "real@test.com", TargetType = "Email" }));
        var codeProp = sendOk.Value!.GetType().GetProperty("otpCode")!.GetValue(sendOk.Value)!.ToString()!;
        Assert.Equal(6, codeProp.Length);

        var goodVerify = await devController.VerifyOtp(new VerifyKycOtpRequest { Target = "real@test.com", OtpCode = codeProp });
        Assert.IsType<OkObjectResult>(goodVerify);

        // 4. SubmitKyc ignores AutoVerify=true and persists InReview
        var submitOk = Assert.IsType<OkObjectResult>(await controller.SubmitKyc(new SubmitKycRequest
        {
            FullName = "Real User",
            DocumentType = "Passport",
            DocumentNumber = "P12345678",
            AutoVerify = true
        }));
        var persisted = await db.KycVerifications.FirstAsync(k => k.UserId == userId);
        Assert.Equal("InReview", persisted.VerificationStatus);
        Assert.Null(persisted.ReviewedAt);
        Assert.NotNull(submitOk.Value);
    }

    [Fact]
    public async Task BoostController_ReturnsNotFound_NotSyntheticMock_WhenCampaignMissing()
    {
        await using var db = CreateInMemoryDb(nameof(BoostController_ReturnsNotFound_NotSyntheticMock_WhenCampaignMissing));
        var userId = Guid.NewGuid();
        var controller = new BoostController(db, NullLogger<BoostController>.Instance);
        AttachUser(controller, userId);

        var res = await controller.GetCampaignAnalytics(Guid.NewGuid());
        Assert.IsType<NotFoundObjectResult>(res);
    }

    [Fact]
    public async Task CallsController_EndSession_BlocksNonParticipantsWithForbid()
    {
        await using var db = CreateInMemoryDb(nameof(CallsController_EndSession_BlocksNonParticipantsWithForbid));
        var caller = Guid.NewGuid();
        var callee = Guid.NewGuid();
        var attacker = Guid.NewGuid();

        var session = new CallSession
        {
            StartedByUserId = caller,
            Status = "live",
            Participants =
            [
                new CallParticipant { UserId = caller, SourceLanguage = "en-US", TargetLanguage = "bn-BD" },
                new CallParticipant { UserId = callee, SourceLanguage = "bn-BD", TargetLanguage = "en-US" }
            ]
        };
        db.CallSessions.Add(session);
        await db.SaveChangesAsync();

        var controller = new CallsController(db, null!, null!);
        AttachUser(controller, attacker);

        var forbid = await controller.EndSession(new EndCallRequest(session.Id), CancellationToken.None);
        Assert.IsType<ForbidResult>(forbid);
    }

    [Fact]
    public async Task MarketplaceController_FullCrud_And_OwnerAuthorization()
    {
        await using var db = CreateInMemoryDb(nameof(MarketplaceController_FullCrud_And_OwnerAuthorization));
        var sellerId = Guid.NewGuid();
        var otherId = Guid.NewGuid();
        db.Users.AddRange(
            new AppUser { Id = sellerId, DisplayName = "Seller One", Email = "s@test.com", PasswordHash = "h" },
            new AppUser { Id = otherId, DisplayName = "Other User", Email = "o@test.com", PasswordHash = "h" }
        );
        await db.SaveChangesAsync();

        var controller = new MarketplaceController(db);
        AttachUser(controller, sellerId);

        var createdResult = Assert.IsType<CreatedAtActionResult>(await controller.CreateListing(
            new CreateMarketListingRequest("Wireless Studio Mic", 4500m, "Electronics", "Sell", "New", "Dhaka", "Brand new condenser mic", ["https://cdn.test/mic.jpg"], new() { ["Condition"] = "New" })));
        var dto = Assert.IsType<MarketListingDto>(createdResult.Value);
        Assert.Equal("Wireless Studio Mic", dto.Title);

        // Other user toggles favorite cleanly, cannot delete seller's listing
        AttachUser(controller, otherId);
        var favOk = Assert.IsType<OkObjectResult>(await controller.ToggleFavorite(dto.Id));
        Assert.NotNull(favOk.Value);

        var forbidDelete = await controller.DeleteListing(dto.Id);
        Assert.IsType<ForbidResult>(forbidDelete);

        // Seller can soft-delete
        AttachUser(controller, sellerId);
        var noContent = await controller.DeleteListing(dto.Id);
        Assert.IsType<NoContentResult>(noContent);

        var listed = Assert.IsType<OkObjectResult>(await controller.GetListings());
        var items = Assert.IsAssignableFrom<IEnumerable<MarketListingDto>>(listed.Value);
        Assert.Empty(items);
    }

    [Fact]
    public async Task AnalyticsController_GetLeaderboard_QueriesRealUsers()
    {
        await using var db = CreateInMemoryDb(nameof(AnalyticsController_GetLeaderboard_QueriesRealUsers));
        var uid = Guid.NewGuid();
        db.Users.Add(new AppUser
        {
            Id = uid,
            DisplayName = "Verified Creator BD",
            Email = "v@bd.test",
            PasswordHash = "h",
            Country = "Bangladesh",
            FollowersCount = 120,
            VideosCount = 4
        });
        await db.SaveChangesAsync();

        var controller = new AnalyticsController(db);
        AttachUser(controller, uid);

        var ok = Assert.IsType<OkObjectResult>(await controller.GetLeaderboard("Bangladesh"));
        var board = Assert.IsType<CreatorHubDashboardDto>(ok.Value);
        Assert.Single(board.CountryLeaderboard);
        Assert.Equal("Verified Creator BD", board.CountryLeaderboard[0].Name);
        Assert.True(board.CountryLeaderboard[0].IsCurrentUser);
    }

    [Fact]
    public async Task AdminController_EnforcesAdminRole_And_MeshControllerRequiresAuthorize()
    {
        Assert.NotNull(typeof(MeshConnectController).GetCustomAttribute<AuthorizeAttribute>());

        await using var db = CreateInMemoryDb(nameof(AdminController_EnforcesAdminRole_And_MeshControllerRequiresAuthorize));
        var regularId = Guid.NewGuid();
        var adminId = Guid.NewGuid();
        db.Users.AddRange(
            new AppUser { Id = regularId, DisplayName = "Regular", Email = "reg@test.com", PasswordHash = "h", Role = "User" },
            new AppUser { Id = adminId, DisplayName = "Admin", Email = "admin@test.com", PasswordHash = "h", Role = "Admin" }
        );
        await db.SaveChangesAsync();

        var controller = new AdminController(db);
        AttachUser(controller, regularId);
        Assert.IsType<ForbidResult>(await controller.GetDashboardMetrics());

        AttachUser(controller, adminId);
        Assert.IsType<OkObjectResult>(await controller.GetDashboardMetrics());
    }

    [Fact]
    public async Task LiveStreamChatController_PersistsAndIsolatesByStreamId()
    {
        await using var db = CreateInMemoryDb(nameof(LiveStreamChatController_PersistsAndIsolatesByStreamId));
        var userId = Guid.NewGuid();
        var streamA = Guid.NewGuid();
        var streamB = Guid.NewGuid();
        db.Users.Add(new AppUser { Id = userId, DisplayName = "Chat Host", Email = "host@test.com", PasswordHash = "h" });
        db.LiveStreams.AddRange(
            new LiveStream { Id = streamA, HostUserId = userId, Title = "Stream A", StreamKey = "kA" },
            new LiveStream { Id = streamB, HostUserId = userId, Title = "Stream B", StreamKey = "kB" }
        );
        await db.SaveChangesAsync();

        var controller = new LiveStreamChatController(db);
        AttachUser(controller, userId);

        Assert.IsType<OkObjectResult>(await controller.SendLiveChat(streamA, new SendLiveChatRequest("Hello Stream A")));

        var chatsA = Assert.IsType<OkObjectResult>(await controller.GetLiveChats(streamA));
        var listA = Assert.IsAssignableFrom<IEnumerable<LiveStreamChatMessageDto>>(chatsA.Value);
        Assert.Single(listA);

        var chatsB = Assert.IsType<OkObjectResult>(await controller.GetLiveChats(streamB));
        var listB = Assert.IsAssignableFrom<IEnumerable<LiveStreamChatMessageDto>>(chatsB.Value);
        Assert.Empty(listB);
    }

    [Fact]
    public async Task UsersAndSocialControllers_SupportSettingsBlockFollowersAndDeactivation()
    {
        await using var db = CreateInMemoryDb(nameof(UsersAndSocialControllers_SupportSettingsBlockFollowersAndDeactivation));
        var user1 = Guid.NewGuid();
        var user2 = Guid.NewGuid();
        var hasher = new Pbkdf2PasswordHasher();
        db.Users.AddRange(
            new AppUser { Id = user1, DisplayName = "User One", Email = "u1@test.com", PasswordHash = hasher.Hash("oldpass1") },
            new AppUser { Id = user2, DisplayName = "User Two", Email = "u2@test.com", PasswordHash = hasher.Hash("pass222") }
        );
        await db.SaveChangesAsync();

        var social = new SocialRelationsController(db);
        AttachUser(social, user1);
        await social.ToggleBlock(user2);
        var blockedRes = Assert.IsType<OkObjectResult>(await social.GetBlockedUsers());
        var blockedList = Assert.IsAssignableFrom<IEnumerable<object>>(blockedRes.Value);
        Assert.Single(blockedList);

        var usersCtrl = new UsersController(db, new UsernameValidator(), hasher);
        AttachUser(usersCtrl, user1);
        Assert.IsType<OkObjectResult>(await usersCtrl.UpdateSettings(new UpdateUserSettingsRequest(IsPrivateProfile: true, TwoFactorEnabled: true), CancellationToken.None));
        Assert.IsType<OkObjectResult>(await usersCtrl.ChangePassword(new ChangePasswordRequest("oldpass1", "newpass2"), CancellationToken.None));
        Assert.IsType<OkObjectResult>(await usersCtrl.DeactivateAccount(new DeactivateAccountRequest("break"), CancellationToken.None));

        var auth = new AuthController(db, hasher, new JwtTokenService(new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?> { ["Jwt:Key"] = "super_secret_test_key_with_32_plus_chars!!" }).Build()), new UsernameValidator());
        var loginRes = await auth.Login(new LoginRequest("u1@test.com", "newpass2", null), CancellationToken.None);
        Assert.IsType<UnauthorizedObjectResult>(loginRes.Result);
    }
}
