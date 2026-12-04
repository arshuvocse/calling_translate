using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Route("api/live")]
public sealed class LiveStreamsController(
    IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetLiveStreams([FromQuery] string? status = "Live", CancellationToken ct = default)
    {
        var query = dbContext.LiveStreams.AsNoTracking().AsQueryable();

        if (!string.IsNullOrWhiteSpace(status))
        {
            query = query.Where(x => x.Status.ToLower() == status.ToLower());
        }

        var streams = await query
            .Include(x => x.HostUser)
            .Include(x => x.Channel)
            .OrderByDescending(x => x.StartedAt)
            .Select(x => new LiveStreamDto(
                x.Id,
                x.ChannelId,
                x.HostUserId,
                x.HostUser != null ? x.HostUser.DisplayName : "Host",
                x.HostUser != null ? (x.HostUser.AvatarUrl ?? string.Empty) : string.Empty,
                x.Channel != null ? x.Channel.Name : null,
                x.Channel != null ? x.Channel.AvatarUrl : null,
                x.Channel != null ? x.Channel.SubscribersCount : 0,
                x.Title,
                x.Description,
                x.Category,
                x.ThumbnailUrl,
                x.StreamKey,
                x.Status,
                x.Visibility,
                x.SpeakingLanguage,
                x.TranslatedLanguagesJson,
                x.EnableChat,
                x.AllowComments,
                x.SaveReplay,
                x.ReplayVideoUrl,
                x.ViewersCount,
                x.LikesCount,
                x.StartedAt,
                x.EndedAt
            ))
            .ToListAsync(ct);

        return Ok(streams);
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetLiveStreamById(Guid id, CancellationToken ct = default)
    {
        var stream = await dbContext.LiveStreams
            .AsNoTracking()
            .Include(x => x.HostUser)
            .Include(x => x.Channel)
            .FirstOrDefaultAsync(x => x.Id == id, ct);

        if (stream == null) return NotFound("Live stream not found.");

        var dto = new LiveStreamDto(
            stream.Id,
            stream.ChannelId,
            stream.HostUserId,
            stream.HostUser != null ? stream.HostUser.DisplayName : "Host",
            stream.HostUser != null ? (stream.HostUser.AvatarUrl ?? string.Empty) : string.Empty,
            stream.Channel != null ? stream.Channel.Name : null,
            stream.Channel != null ? stream.Channel.AvatarUrl : null,
            stream.Channel != null ? stream.Channel.SubscribersCount : 0,
            stream.Title,
            stream.Description,
            stream.Category,
            stream.ThumbnailUrl,
            stream.StreamKey,
            stream.Status,
            stream.Visibility,
            stream.SpeakingLanguage,
            stream.TranslatedLanguagesJson,
            stream.EnableChat,
            stream.AllowComments,
            stream.SaveReplay,
            stream.ReplayVideoUrl,
            stream.ViewersCount,
            stream.LikesCount,
            stream.StartedAt,
            stream.EndedAt
        );

        return Ok(dto);
    }

    [HttpPost("start")]
    [Authorize]
    public async Task<IActionResult> StartLiveStream([FromBody] StartLiveStreamDto request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Title))
            return BadRequest("Title is required for live stream.");

        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null) return Unauthorized();

        Channel? channel = null;
        if (request.ChannelId.HasValue)
        {
            channel = await dbContext.Channels.FirstOrDefaultAsync(x => x.Id == request.ChannelId.Value && x.UserId == userId, ct);
        }

        var stream = new LiveStream
        {
            ChannelId = channel?.Id,
            HostUserId = userId,
            Title = request.Title.Trim(),
            Description = request.Description?.Trim(),
            Category = request.Category ?? "General",
            ThumbnailUrl = request.ThumbnailUrl,
            StreamKey = $"live_{Guid.NewGuid():N}",
            Status = "Live",
            Visibility = request.Visibility ?? "Public",
            SpeakingLanguage = request.SpeakingLanguage ?? user.PreferredSourceLanguage,
            EnableChat = request.EnableChat,
            AllowComments = request.AllowComments,
            SaveReplay = request.SaveReplay,
            ViewersCount = 1,
            LikesCount = 0,
            StartedAt = DateTime.UtcNow
        };

        dbContext.LiveStreams.Add(stream);
        user.LiveStreamsCount++;
        if (channel != null) channel.LiveCount++;

        // Notify followers / subscribers
        var followers = await dbContext.UserFollowers.Where(f => f.FollowingUserId == userId).Select(f => f.FollowerUserId).ToListAsync(ct);
        foreach (var followerId in followers)
        {
            dbContext.Notifications.Add(new NotificationItem
            {
                UserId = followerId,
                ActorUserId = userId,
                Type = "Live",
                Category = "Live",
                Title = "🔴 Live Now",
                Body = $"{(channel != null ? channel.Name : user.DisplayName)} is live now: \"{stream.Title}\"",
                TargetType = "Live",
                TargetId = stream.Id,
                DeepLinkUrl = $"/live/{stream.Id}",
                CreatedAt = DateTime.UtcNow
            });
        }

        await dbContext.SaveChangesAsync(ct);

        return Ok(new LiveStreamDto(
            stream.Id,
            stream.ChannelId,
            stream.HostUserId,
            user.DisplayName,
            user.AvatarUrl ?? string.Empty,
            channel?.Name,
            channel?.AvatarUrl,
            channel?.SubscribersCount ?? 0,
            stream.Title,
            stream.Description,
            stream.Category,
            stream.ThumbnailUrl,
            stream.StreamKey,
            stream.Status,
            stream.Visibility,
            stream.SpeakingLanguage,
            stream.TranslatedLanguagesJson,
            stream.EnableChat,
            stream.AllowComments,
            stream.SaveReplay,
            stream.ReplayVideoUrl,
            stream.ViewersCount,
            stream.LikesCount,
            stream.StartedAt,
            stream.EndedAt
        ));
    }

    [HttpPost("{id:guid}/end")]
    [Authorize]
    public async Task<IActionResult> EndLiveStream(Guid id, [FromBody] EndLiveStreamRequest? request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(x => x.Id == id && x.HostUserId == userId, ct);
        if (stream == null) return NotFound("Live stream not found or unauthorized.");

        stream.Status = "Ended";
        stream.EndedAt = DateTime.UtcNow;
        if (!string.IsNullOrWhiteSpace(request?.ReplayVideoUrl))
        {
            stream.ReplayVideoUrl = request.ReplayVideoUrl.Trim();
        }

        // Optional: Publish as full video if requested
        if (request?.PublishAsFullVideo == true && !string.IsNullOrWhiteSpace(stream.ReplayVideoUrl))
        {
            var video = new VideoItem
            {
                AuthorId = userId,
                ChannelId = stream.ChannelId,
                Title = stream.Title,
                Description = $"Live Stream Replay from {stream.StartedAt:MMM dd, yyyy}. {stream.Description}",
                VideoType = "Full",
                Category = stream.Category,
                VideoUrl = stream.ReplayVideoUrl,
                ThumbnailUrl = stream.ThumbnailUrl ?? string.Empty,
                Duration = $"{(stream.EndedAt.Value - stream.StartedAt).Minutes:D2}:{(stream.EndedAt.Value - stream.StartedAt).Seconds:D2}",
                Privacy = stream.Visibility,
                OriginalLanguage = stream.SpeakingLanguage,
                ProcessingStatus = "Ready",
                ViewsCount = stream.ViewersCount,
                LikesCount = stream.LikesCount,
                CreatedAt = DateTime.UtcNow
            };
            dbContext.VideoItems.Add(video);
        }

        await dbContext.SaveChangesAsync(ct);

        return Ok(new { stream.Id, stream.Status, stream.EndedAt, stream.ReplayVideoUrl });
    }

    [HttpPost("{id:guid}/like")]
    public async Task<IActionResult> LikeLiveStream(Guid id, CancellationToken ct = default)
    {
        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(x => x.Id == id, ct);
        if (stream == null) return NotFound();

        stream.LikesCount++;
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { stream.Id, stream.LikesCount });
    }

    [HttpGet("{id:guid}/guests")]
    public async Task<IActionResult> GetLiveStreamGuests(Guid id, CancellationToken ct = default)
    {
        var streamExists = await dbContext.LiveStreams.AnyAsync(x => x.Id == id, ct);
        if (!streamExists) return NotFound(new { message = "Live stream not found." });

        var guests = await dbContext.LiveStreamGuests
            .AsNoTracking()
            .Where(g => g.LiveStreamId == id && g.Status == "Active")
            .OrderBy(g => g.JoinedAt ?? g.RequestedAt)
            .Select(g => new
            {
                g.Id,
                g.LiveStreamId,
                g.GuestUserId,
                g.GuestName,
                g.GuestAvatar,
                g.Role,
                g.Status,
                g.IsMuted,
                g.IsVideoEnabled,
                g.RequestedAt,
                g.JoinedAt
            })
            .ToListAsync(ct);

        return Ok(guests);
    }

    [HttpPost("{id:guid}/guests/{guestUserId:guid}/mute")]
    [Authorize]
    public async Task<IActionResult> MuteLiveGuest(
        Guid id,
        Guid guestUserId,
        [FromBody] MuteLiveGuestRequest? request = null,
        CancellationToken ct = default)
    {
        var callerId = GetUserId();
        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(x => x.Id == id, ct);
        if (stream == null) return NotFound(new { message = "Live stream not found." });
        if (stream.HostUserId != callerId) return Forbid();

        var guest = await dbContext.LiveStreamGuests
            .FirstOrDefaultAsync(g => g.LiveStreamId == id && g.GuestUserId == guestUserId && g.Status == "Active", ct);
        if (guest == null) return NotFound(new { message = "Active guest not found in this live stream." });

        guest.IsMuted = request?.IsMuted ?? !guest.IsMuted;
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { liveStreamId = id, guestUserId, isMuted = guest.IsMuted });
    }

    [HttpDelete("{id:guid}/guests/{guestUserId:guid}")]
    [Authorize]
    public async Task<IActionResult> RemoveLiveGuest(Guid id, Guid guestUserId, CancellationToken ct = default)
    {
        var callerId = GetUserId();
        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(x => x.Id == id, ct);
        if (stream == null) return NotFound(new { message = "Live stream not found." });

        if (callerId != stream.HostUserId && callerId != guestUserId)
            return Forbid();

        var guest = await dbContext.LiveStreamGuests
            .FirstOrDefaultAsync(g => g.LiveStreamId == id && g.GuestUserId == guestUserId, ct);
        if (guest == null) return NotFound(new { message = "Guest not found in this live stream." });

        guest.Status = "Left";
        guest.LeftAt = DateTimeOffset.UtcNow;
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { success = true, liveStreamId = id, guestUserId });
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

public record EndLiveStreamRequest(bool PublishAsFullVideo, string? ReplayVideoUrl = null);
public record MuteLiveGuestRequest(bool? IsMuted = null);
