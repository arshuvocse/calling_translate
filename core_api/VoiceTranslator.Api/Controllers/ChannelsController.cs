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
[Authorize]
public sealed class ChannelsController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> GetChannels([FromQuery] string? category = null, CancellationToken ct = default)
    {
        var query = dbContext.Channels.AsNoTracking().AsQueryable();
        if (!string.IsNullOrWhiteSpace(category) && !category.Equals("All", StringComparison.OrdinalIgnoreCase))
        {
            query = query.Where(c => c.Category.ToLower() == category.ToLower());
        }

        var channels = await query
            .OrderByDescending(c => c.SubscribersCount)
            .Select(c => new ChannelDto(
                c.Id,
                c.UserId,
                c.Name,
                c.Handle,
                c.Description,
                c.AvatarUrl ?? "https://i.pravatar.cc/150?img=12",
                c.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?auto=format&fit=crop&w=1200&q=80",
                c.Category,
                c.WebsiteUrl,
                c.SocialLinksJson,
                c.ContactEmail,
                c.IsVerified,
                c.SubscribersCount,
                c.VideosCount,
                c.ShortsCount,
                c.LiveCount,
                false,
                c.CreatedAt
            ))
            .ToListAsync(ct);

        return Ok(channels);
    }

    [HttpGet("me")]
    public async Task<IActionResult> GetMyChannel(CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var channel = await dbContext.Channels
            .AsNoTracking()
            .FirstOrDefaultAsync(x => x.UserId == userId, cancellationToken);

        if (channel is null) return NotFound(new { message = "User does not have a channel yet." });

        var videosCount = await dbContext.VideoItems.CountAsync(v => v.ChannelId == channel.Id && v.VideoType == "Full", cancellationToken);
        var shortsCount = await dbContext.VideoItems.CountAsync(v => v.ChannelId == channel.Id && v.VideoType == "Quick", cancellationToken);
        var liveCount = await dbContext.LiveStreams.CountAsync(l => l.ChannelId == channel.Id, cancellationToken);
        var subsCount = await dbContext.ChannelSubscribers.CountAsync(s => s.ChannelId == channel.Id, cancellationToken);

        var dto = new ChannelDto(
            channel.Id,
            channel.UserId,
            channel.Name,
            channel.Handle,
            channel.Description,
            channel.AvatarUrl ?? "https://i.pravatar.cc/150?img=12",
            channel.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?auto=format&fit=crop&w=1200&q=80",
            channel.Category,
            channel.WebsiteUrl,
            channel.SocialLinksJson,
            channel.ContactEmail,
            channel.IsVerified,
            subsCount,
            videosCount,
            shortsCount,
            liveCount,
            false,
            channel.CreatedAt
        );

        return Ok(dto);
    }

    [HttpGet("{id:guid}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetChannelById(Guid id, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();
        var channel = await dbContext.Channels
            .AsNoTracking()
            .FirstOrDefaultAsync(x => x.Id == id, cancellationToken);

        if (channel is null) return NotFound("Channel was not found.");

        var videosCount = await dbContext.VideoItems.CountAsync(v => v.ChannelId == channel.Id && v.VideoType == "Full", cancellationToken);
        var shortsCount = await dbContext.VideoItems.CountAsync(v => v.ChannelId == channel.Id && v.VideoType == "Quick", cancellationToken);
        var liveCount = await dbContext.LiveStreams.CountAsync(l => l.ChannelId == channel.Id, cancellationToken);
        var subsCount = await dbContext.ChannelSubscribers.CountAsync(s => s.ChannelId == channel.Id, cancellationToken);
        var isSubscribed = currentUserId != Guid.Empty && await dbContext.ChannelSubscribers.AnyAsync(s => s.ChannelId == channel.Id && s.SubscriberUserId == currentUserId, cancellationToken);

        var dto = new ChannelDto(
            channel.Id,
            channel.UserId,
            channel.Name,
            channel.Handle,
            channel.Description,
            channel.AvatarUrl ?? "https://i.pravatar.cc/150?img=12",
            channel.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?auto=format&fit=crop&w=1200&q=80",
            channel.Category,
            channel.WebsiteUrl,
            channel.SocialLinksJson,
            channel.ContactEmail,
            channel.IsVerified,
            subsCount,
            videosCount,
            shortsCount,
            liveCount,
            isSubscribed,
            channel.CreatedAt
        );

        return Ok(dto);
    }

    [HttpPost]
    public async Task<IActionResult> CreateChannel([FromBody] CreateChannelDto request, CancellationToken cancellationToken)
    {
        var userId = GetUserId();

        if (string.IsNullOrWhiteSpace(request.Name))
            return BadRequest("Channel name is required.");

        var existing = await dbContext.Channels.FirstOrDefaultAsync(x => x.UserId == userId, cancellationToken);
        if (existing is not null)
            return Conflict("User already has a channel.");

        var handle = string.IsNullOrWhiteSpace(request.Handle)
            ? "@" + request.Name.Trim().ToLowerInvariant().Replace(" ", "")
            : (request.Handle.StartsWith('@') ? request.Handle.Trim() : "@" + request.Handle.Trim());

        if (await dbContext.Channels.AnyAsync(x => x.Handle.ToLower() == handle.ToLower(), cancellationToken))
        {
            handle += "_" + Guid.NewGuid().ToString("N")[..4];
        }

        var channel = new Channel
        {
            UserId = userId,
            Name = request.Name.Trim(),
            Handle = handle,
            Description = request.Description?.Trim(),
            AvatarUrl = request.AvatarUrl ?? "https://i.pravatar.cc/150?img=12",
            CoverPhotoUrl = request.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?auto=format&fit=crop&w=1200&q=80",
            Category = request.Category ?? "General",
            WebsiteUrl = request.WebsiteUrl,
            ContactEmail = request.ContactEmail,
            IsVerified = false,
            SubscribersCount = 0,
            VideosCount = 0,
            ShortsCount = 0,
            LiveCount = 0,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.Channels.Add(channel);
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new ChannelDto(
            channel.Id,
            channel.UserId,
            channel.Name,
            channel.Handle,
            channel.Description,
            channel.AvatarUrl,
            channel.CoverPhotoUrl,
            channel.Category,
            channel.WebsiteUrl,
            channel.SocialLinksJson,
            channel.ContactEmail,
            channel.IsVerified,
            0, 0, 0, 0, false,
            channel.CreatedAt
        ));
    }

    [HttpGet("{id:guid}/tabs/{tab}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetChannelTab(Guid id, string tab, CancellationToken cancellationToken)
    {
        switch (tab.ToLower())
        {
            case "home":
                var latestVideos = await dbContext.VideoItems
                    .AsNoTracking()
                    .Where(v => v.ChannelId == id)
                    .OrderByDescending(v => v.CreatedAt)
                    .Take(8)
                    .ToListAsync(cancellationToken);
                var latestPosts = await dbContext.ChannelPosts
                    .AsNoTracking()
                    .Where(p => p.ChannelId == id)
                    .OrderByDescending(p => p.CreatedAt)
                    .Take(4)
                    .ToListAsync(cancellationToken);
                var activeLive = await dbContext.LiveStreams
                    .AsNoTracking()
                    .Where(l => l.ChannelId == id && l.Status == "Live")
                    .FirstOrDefaultAsync(cancellationToken);
                return Ok(new { latestVideos, latestPosts, activeLive });

            case "videos":
                var videos = await dbContext.VideoItems
                    .AsNoTracking()
                    .Where(v => v.ChannelId == id && v.VideoType.ToLower() == "full")
                    .OrderByDescending(v => v.CreatedAt)
                    .ToListAsync(cancellationToken);
                return Ok(videos);

            case "shorts":
                var shorts = await dbContext.VideoItems
                    .AsNoTracking()
                    .Where(v => v.ChannelId == id && v.VideoType.ToLower() == "quick")
                    .OrderByDescending(v => v.CreatedAt)
                    .ToListAsync(cancellationToken);
                return Ok(shorts);

            case "live":
                var liveStreams = await dbContext.LiveStreams
                    .AsNoTracking()
                    .Where(l => l.ChannelId == id)
                    .OrderByDescending(l => l.StartedAt)
                    .ToListAsync(cancellationToken);
                return Ok(liveStreams);

            case "posts":
                var posts = await dbContext.ChannelPosts
                    .AsNoTracking()
                    .Where(p => p.ChannelId == id)
                    .OrderByDescending(p => p.CreatedAt)
                    .ToListAsync(cancellationToken);
                return Ok(posts);

            case "playlists":
                var playlists = await dbContext.Playlists
                    .AsNoTracking()
                    .Include(p => p.Items)
                    .ThenInclude(i => i.Video)
                    .Where(p => p.ChannelId == id)
                    .OrderByDescending(p => p.CreatedAt)
                    .ToListAsync(cancellationToken);
                return Ok(playlists);

            case "about":
                var channel = await dbContext.Channels.AsNoTracking().FirstOrDefaultAsync(c => c.Id == id, cancellationToken);
                return Ok(channel);

            default:
                return BadRequest("Invalid channel tab specified.");
        }
    }

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> EditChannel(Guid id, [FromBody] CreateChannelDto request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var channel = await dbContext.Channels.FirstOrDefaultAsync(c => c.Id == id && c.UserId == userId, ct);
        if (channel is null) return NotFound("Channel not found or unauthorized.");

        if (!string.IsNullOrWhiteSpace(request.Name)) channel.Name = request.Name.Trim();
        if (request.Description != null) channel.Description = request.Description.Trim();
        if (request.AvatarUrl != null) channel.AvatarUrl = request.AvatarUrl;
        if (request.CoverPhotoUrl != null) channel.CoverPhotoUrl = request.CoverPhotoUrl;
        if (request.Category != null) channel.Category = request.Category;
        if (request.WebsiteUrl != null) channel.WebsiteUrl = request.WebsiteUrl;
        if (request.ContactEmail != null) channel.ContactEmail = request.ContactEmail;

        await dbContext.SaveChangesAsync(ct);
        return Ok(channel);
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> DeleteChannel(Guid id, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var channel = await dbContext.Channels.FirstOrDefaultAsync(c => c.Id == id && c.UserId == userId, ct);
        if (channel is null) return NotFound("Channel not found or unauthorized.");

        dbContext.Channels.Remove(channel);
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { message = "Channel deleted successfully." });
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}
