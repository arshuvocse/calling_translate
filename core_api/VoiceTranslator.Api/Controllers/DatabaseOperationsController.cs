using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/db")]
public sealed class DatabaseOperationsController(ISqlDapperRepository dapperRepo, ILogger<DatabaseOperationsController> logger) : ControllerBase
{
    [HttpGet("sp/dashboard")]
    public async Task<IActionResult> GetDashboardSummaryViaSp(CancellationToken cancellationToken)
    {
        try {
            var summary = await dapperRepo.QueryFirstSpAsync<SpDashboardSummaryDto>("sp_GetGalaxyDashboardSummary", cancellationToken: cancellationToken);
            if (summary != null) return Ok(summary);
            return NotFound(new { message = "Dashboard summary not found via stored procedure." });
        } catch (Exception ex) {
            logger.LogError(ex, "Error executing sp_GetGalaxyDashboardSummary");
            return StatusCode(500, new { message = "Database error executing sp_GetGalaxyDashboardSummary", error = ex.Message });
        }
    }

    [HttpGet("sp/channels/{userId:guid}")]
    public async Task<IActionResult> GetChannelDetailsViaSp(Guid userId, CancellationToken cancellationToken)
    {
        try {
            var channel = await dapperRepo.QueryFirstSpAsync<SpChannelDetailsDto>("sp_GetUserChannelDetails", new { UserId = userId }, cancellationToken);
            if (channel != null) return Ok(channel);
            return NotFound("Channel details not found via Stored Procedure.");
        } catch (Exception ex) {
            logger.LogError(ex, "Error executing sp_GetUserChannelDetails for user {UserId}", userId);
            return StatusCode(500, new { message = "Database error executing sp_GetUserChannelDetails", error = ex.Message });
        }
    }

    [HttpGet("sp/livestreams")]
    public async Task<IActionResult> GetLiveStreamsViaSp([FromQuery] string? status = "Live", CancellationToken cancellationToken = default)
    {
        try {
            var streams = await dapperRepo.QuerySpAsync<SpLiveStreamDto>("sp_GetLiveStreamsWithViewers", new { Status = status }, cancellationToken);
            return Ok(streams);
        } catch (Exception ex) {
            logger.LogError(ex, "Error executing sp_GetLiveStreamsWithViewers");
            return StatusCode(500, new { message = "Database error executing sp_GetLiveStreamsWithViewers", error = ex.Message });
        }
    }

    [HttpPost("sp/comments")]
    [Authorize]
    public async Task<IActionResult> AddVideoCommentViaSp([FromBody] SpAddCommentRequest request, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(request.CommentText))
            return BadRequest("Comment is required.");

        var userId = GetUserId();
        if (userId == Guid.Empty) return Unauthorized();

        try {
            var result = await dapperRepo.QueryFirstSpAsync<SpCommentResultDto>(
                "sp_AddVideoCommentAndIncrementCount",
                new { VideoId = request.VideoId, UserId = userId, CommentText = request.CommentText.Trim() },
                cancellationToken
            );
            if (result != null) return Ok(result);
            return StatusCode(500, new { message = "Failed to add comment via Stored Procedure." });
        } catch (Exception ex) {
            logger.LogError(ex, "Error executing sp_AddVideoCommentAndIncrementCount for VideoId {VideoId}", request.VideoId);
            return StatusCode(500, new { message = "Database error executing sp_AddVideoCommentAndIncrementCount", error = ex.Message });
        }
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

public record SpDashboardSummaryDto(int TotalUsers, int ActiveCalls, int TotalTranslations, int ActiveRooms, int TotalSpaces, int TotalVideos, int LiveStreamsCount);
public record SpChannelDetailsDto(Guid Id, Guid UserId, string Name, string Handle, string? Description, string? AvatarUrl, int SubscribersCount, DateTime CreatedAt, string OwnerName, string OwnerEmail);
public record SpLiveStreamDto(Guid Id, Guid? ChannelId, string? ChannelName, string HostName, string? HostAvatar, string Title, string Category, string StreamKey, string Status, int ViewersCount, DateTime StartedAt);
public record SpAddCommentRequest(Guid VideoId, string CommentText);
public record SpCommentResultDto(Guid Id, Guid VideoId, Guid UserId, string CommentText, DateTime CreatedAt);
