using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Api.Controllers;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Domain.Entities;
using VoiceTranslator.Infrastructure.Persistence;
using Xunit;

namespace VoiceTranslator.Tests;

public class CreatorDashboardTests
{
    private static ApplicationDbContext CreateInMemoryContext(string dbName)
    {
        var options = new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseInMemoryDatabase(databaseName: dbName)
            .Options;
        return new ApplicationDbContext(options);
    }

    private static AnalyticsController CreateControllerWithUser(ApplicationDbContext db, Guid userId)
    {
        var controller = new AnalyticsController(db);
        var identity = new ClaimsIdentity(
        [
            new Claim(JwtRegisteredClaimNames.Sub, userId.ToString()),
            new Claim(ClaimTypes.NameIdentifier, userId.ToString())
        ], "TestAuth");
        controller.ControllerContext = new ControllerContext
        {
            HttpContext = new DefaultHttpContext { User = new ClaimsPrincipal(identity) }
        };
        return controller;
    }

    [Fact]
    public async Task GetSkayHighCreatorDashboard_SeedsAndReturnsExpectedMetrics()
    {
        await using var db = CreateInMemoryContext(nameof(GetSkayHighCreatorDashboard_SeedsAndReturnsExpectedMetrics));
        var userId = Guid.NewGuid();
        db.Users.Add(new AppUser
        {
            Id = userId,
            DisplayName = "SkayHigh Creator",
            Email = "creator@skayhigh.test",
            PasswordHash = "hash"
        });
        db.LiveStreams.Add(new LiveStream
        {
            HostUserId = userId,
            Title = "Live AI Translation Q&A",
            Status = "Ended",
            ViewersCount = 320,
            LikesCount = 95,
            StartedAt = DateTime.UtcNow.AddMinutes(-90),
            EndedAt = DateTime.UtcNow.AddMinutes(-10)
        });
        await db.SaveChangesAsync();

        var controller = CreateControllerWithUser(db, userId);
        var result = await controller.GetSkayHighCreatorDashboard("28d", "28d", CancellationToken.None);

        var ok = Assert.IsType<OkObjectResult>(result);
        var dto = Assert.IsType<SkayHighCreatorDashboardDto>(ok.Value);

        Assert.Equal("28d", dto.Timeframe);
        Assert.True(dto.TimeSpent.TotalMinutes > 0);
        Assert.Equal(28, dto.TimeSpent.DailyBars.Count);
        Assert.Equal(12850, dto.Stars.TotalStars);
        Assert.Equal(9500, dto.Stars.LiveStars);
        Assert.Equal(3350, dto.Stars.CommentStars);
        Assert.Equal("Silver", dto.Stars.LevelName);
        Assert.Equal(1, dto.LiveSummary.TotalLives);
        Assert.Equal(8650, dto.GiftsReceived.TotalGifts);
    }

    [Fact]
    public async Task RecordUsageHeartbeat_And_RecordStarGift_PersistAndReflectInDashboard()
    {
        await using var db = CreateInMemoryContext(nameof(RecordUsageHeartbeat_And_RecordStarGift_PersistAndReflectInDashboard));
        var creatorId = Guid.NewGuid();
        var fanId = Guid.NewGuid();
        db.Users.AddRange(
            new AppUser { Id = creatorId, DisplayName = "Creator One", Email = "c1@skayhigh.test", PasswordHash = "hash" },
            new AppUser { Id = fanId, DisplayName = "Fan Supporter", Email = "fan@skayhigh.test", PasswordHash = "hash" }
        );
        await db.SaveChangesAsync();

        var creatorController = CreateControllerWithUser(db, creatorId);
        await creatorController.GetSkayHighCreatorDashboard("28d", "28d", CancellationToken.None);

        var heartbeatResult = await creatorController.RecordUsageHeartbeat(new RecordUsageHeartbeatRequest(600), CancellationToken.None);
        Assert.IsType<OkObjectResult>(heartbeatResult);

        var fanController = CreateControllerWithUser(db, fanId);
        var giftResult = await fanController.RecordStarGift(
            new RecordStarGiftRequest(creatorId, "Gift", 500, "Rocket", "🚀", 1, null),
            CancellationToken.None);
        Assert.IsType<OkObjectResult>(giftResult);

        var afterResult = await creatorController.GetSkayHighCreatorDashboard("28d", "28d", CancellationToken.None);
        var okAfter = Assert.IsType<OkObjectResult>(afterResult);
        var dtoAfter = Assert.IsType<SkayHighCreatorDashboardDto>(okAfter.Value);

        Assert.Equal(12850 + 500, dtoAfter.Stars.TotalStars);
        Assert.Equal(500, dtoAfter.Stars.GiftStars);
        Assert.Equal(8650 + 1, dtoAfter.GiftsReceived.TotalGifts);
        Assert.True(dtoAfter.UnreadNotificationsCount >= 1);
    }
}
