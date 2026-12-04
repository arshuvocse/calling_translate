using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class AdminController(
    IApplicationDbContext dbContext,
    IConfiguration? configuration = null) : ControllerBase
{
    private async Task<bool> IsAdminAsync(CancellationToken ct)
    {
        if (User.IsInRole("Admin")) return true;

        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub)
                  ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(sub, out var userId) || userId == Guid.Empty) return false;

        var user = await dbContext.Users
            .AsNoTracking()
            .Where(u => u.Id == userId)
            .Select(u => new { u.Role, u.Email })
            .FirstOrDefaultAsync(ct);

        if (user == null) return false;
        if (string.Equals(user.Role, "Admin", StringComparison.OrdinalIgnoreCase)) return true;

        var adminEmails = configuration?["Admin:Emails"];
        if (!string.IsNullOrWhiteSpace(adminEmails))
        {
            var allowed = adminEmails.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
            if (allowed.Any(e => string.Equals(e, user.Email, StringComparison.OrdinalIgnoreCase)))
                return true;
        }

        return false;
    }

    [HttpGet("dashboard")]
    public async Task<IActionResult> GetDashboardMetrics(CancellationToken ct = default)
    {
        if (!await IsAdminAsync(ct)) return Forbid();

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
            .Take(20)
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
        if (!await IsAdminAsync(ct)) return Forbid();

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
        if (!await IsAdminAsync(ct)) return Forbid();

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

    [HttpGet("users")]
    public async Task<IActionResult> GetUsers(
        [FromQuery] string? q = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 100,
        CancellationToken ct = default)
    {
        if (!await IsAdminAsync(ct)) return Forbid();

        var query = dbContext.Users.AsNoTracking();
        if (!string.IsNullOrWhiteSpace(q))
        {
            var term = q.Trim().ToLowerInvariant();
            query = query.Where(u =>
                u.DisplayName.ToLower().Contains(term) ||
                u.Email.ToLower().Contains(term) ||
                (u.PhoneNumber != null && u.PhoneNumber.Contains(term)) ||
                (u.Username != null && u.Username.ToLower().Contains(term)));
        }

        var safePage = Math.Max(1, page);
        var safePageSize = Math.Clamp(pageSize, 1, 500);

        var users = await query
            .OrderByDescending(u => u.CreatedAt)
            .Skip((safePage - 1) * safePageSize)
            .Take(safePageSize)
            .Select(u => new
            {
                id = u.Id,
                displayName = u.DisplayName,
                email = u.Email,
                phoneNumber = u.PhoneNumber,
                role = u.Role,
                isVerified = u.IsVerified,
                isDeactivated = u.IsDeactivated,
                createdAt = u.CreatedAt
            })
            .ToListAsync(ct);

        return Ok(users);
    }

    [HttpPost("users/{userId:guid}/verify")]
    public async Task<IActionResult> SetUserVerification(
        Guid userId,
        [FromBody] AdminSetUserVerificationRequest request,
        CancellationToken ct = default)
    {
        if (!await IsAdminAsync(ct)) return Forbid();

        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null) return NotFound("User not found.");

        user.IsVerified = request.IsVerified;

        var channels = await dbContext.Channels
            .Where(c => c.UserId == userId)
            .ToListAsync(ct);
        foreach (var channel in channels)
        {
            channel.IsVerified = request.IsVerified;
        }

        await dbContext.SaveChangesAsync(ct);

        return Ok(new
        {
            userId = user.Id,
            isVerified = user.IsVerified,
            updatedChannels = channels.Count,
            message = user.IsVerified ? "Verified badge granted." : "Verified badge revoked."
        });
    }
}

public record ResolveReportRequest(string? Resolution, string? AdminNotes, bool TakeAction);
public record AdminSetUserVerificationRequest(bool IsVerified);
