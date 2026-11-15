using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class AdminController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet("dashboard")]
    public async Task<IActionResult> GetDashboardMetrics(CancellationToken ct = default)
    {
        var totalUsers = await dbContext.Users.CountAsync(ct);
        var totalChannels = await dbContext.Channels.CountAsync(ct);
        var totalPosts = await dbContext.ChannelPosts.CountAsync(ct);
        var totalShorts = await dbContext.VideoItems.CountAsync(v => v.VideoType == "Quick", ct);
        var totalVideos = await dbContext.VideoItems.CountAsync(v => v.VideoType == "Full", ct);
        var totalLiveStreams = await dbContext.LiveStreams.CountAsync(ct);
        var pendingReports = await dbContext.Reports.CountAsync(r => r.Status == "Pending", ct);

        var recentReports = await dbContext.Reports
            .AsNoTracking()
            .OrderByDescending(r => r.CreatedAt)
            .Take(10)
            .Select(r => new
            {
                r.Id,
                r.TargetType,
                r.TargetId,
                r.Reason,
                r.Details,
                r.Status,
                r.CreatedAt
            })
            .ToListAsync(ct);

        return Ok(new
        {
            totalUsers,
            totalChannels,
            totalPosts,
            totalShorts,
            totalVideos,
            totalLiveStreams,
            pendingReports,
            recentReports
        });
    }

    [HttpPost("reports/{id:guid}/resolve")]
    public async Task<IActionResult> ResolveReport(Guid id, [FromBody] ResolveReportRequest request, CancellationToken ct = default)
    {
        var report = await dbContext.Reports.FirstOrDefaultAsync(r => r.Id == id, ct);
        if (report == null) return NotFound("Report not found.");

        report.Status = request.Resolution ?? "Resolved";
        report.AdminNotes = request.AdminNotes;
        report.ResolvedAt = DateTime.UtcNow;

        if (request.TakeAction && report.TargetType.Equals("Post", StringComparison.OrdinalIgnoreCase))
        {
            var post = await dbContext.ChannelPosts.FirstOrDefaultAsync(p => p.Id == report.TargetId, ct);
            if (post != null) dbContext.ChannelPosts.Remove(post);
        }
        else if (request.TakeAction && (report.TargetType.Equals("Video", StringComparison.OrdinalIgnoreCase) || report.TargetType.Equals("Short", StringComparison.OrdinalIgnoreCase)))
        {
            var video = await dbContext.VideoItems.FirstOrDefaultAsync(v => v.Id == report.TargetId, ct);
            if (video != null) dbContext.VideoItems.Remove(video);
        }
        else if (request.TakeAction && report.TargetType.Equals("Live", StringComparison.OrdinalIgnoreCase))
        {
            var live = await dbContext.LiveStreams.FirstOrDefaultAsync(l => l.Id == report.TargetId, ct);
            if (live != null)
            {
                live.Status = "Ended";
                live.EndedAt = DateTime.UtcNow;
            }
        }

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { report.Id, report.Status, report.ResolvedAt });
    }

    [HttpPost("content/{contentType}/{id:guid}/remove")]
    public async Task<IActionResult> RemoveContent(string contentType, Guid id, CancellationToken ct = default)
    {
        switch (contentType.ToLower())
        {
            case "post":
                var post = await dbContext.ChannelPosts.FirstOrDefaultAsync(p => p.Id == id, ct);
                if (post != null) dbContext.ChannelPosts.Remove(post);
                break;
            case "video":
            case "short":
                var video = await dbContext.VideoItems.FirstOrDefaultAsync(v => v.Id == id, ct);
                if (video != null) dbContext.VideoItems.Remove(video);
                break;
            case "live":
                var live = await dbContext.LiveStreams.FirstOrDefaultAsync(l => l.Id == id, ct);
                if (live != null) { live.Status = "Ended"; live.EndedAt = DateTime.UtcNow; }
                break;
            case "comment":
                var comment = await dbContext.PostComments.FirstOrDefaultAsync(c => c.Id == id, ct);
                if (comment != null) dbContext.PostComments.Remove(comment);
                break;
            default:
                return BadRequest("Invalid content type.");
        }

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { message = $"Content of type {contentType} removed successfully." });
    }
}

public record ResolveReportRequest(string? Resolution, string? AdminNotes, bool TakeAction);
