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
public sealed class PlaylistsController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> GetPlaylists([FromQuery] Guid? userId = null, [FromQuery] Guid? channelId = null, CancellationToken ct = default)
    {
        var query = dbContext.Playlists
            .AsNoTracking()
            .Include(p => p.Items)
            .ThenInclude(i => i.Video)
            .ThenInclude(v => v!.Author)
            .AsQueryable();

        if (userId.HasValue) query = query.Where(p => p.UserId == userId.Value);
        if (channelId.HasValue) query = query.Where(p => p.ChannelId == channelId.Value);

        var playlists = await query
            .OrderByDescending(p => p.CreatedAt)
            .Select(p => new PlaylistDto(
                p.Id,
                p.UserId,
                p.ChannelId,
                p.Name,
                p.Description,
                p.Visibility,
                p.Items.Count,
                p.Items.OrderBy(i => i.Position).Select(i => i.Video != null ? i.Video.ThumbnailUrl : null).FirstOrDefault(),
                p.CreatedAt,
                p.Items.OrderBy(i => i.Position).Select(i => new PlaylistItemDto(
                    i.Id,
                    i.VideoId,
                    i.Video != null ? i.Video.Title : "Video",
                    i.Video != null ? i.Video.ThumbnailUrl : "https://i.pravatar.cc/150",
                    i.Video != null ? i.Video.Duration : "00:00",
                    i.Video != null && i.Video.Author != null ? i.Video.Author.DisplayName : "Creator",
                    i.Position,
                    i.AddedAt
                )).ToList()
            ))
            .ToListAsync(ct);

        return Ok(playlists);
    }

    [HttpPost]
    public async Task<IActionResult> CreatePlaylist([FromBody] CreatePlaylistRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Name)) return BadRequest("Playlist name is required.");

        var userId = GetUserId();
        var playlist = new Playlist
        {
            UserId = userId,
            ChannelId = request.ChannelId,
            Name = request.Name.Trim(),
            Description = request.Description?.Trim(),
            Visibility = request.Visibility ?? "Public",
            CreatedAt = DateTime.UtcNow
        };

        dbContext.Playlists.Add(playlist);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new PlaylistDto(
            playlist.Id,
            playlist.UserId,
            playlist.ChannelId,
            playlist.Name,
            playlist.Description,
            playlist.Visibility,
            0,
            null,
            playlist.CreatedAt,
            []
        ));
    }

    [HttpPost("{id:guid}/items")]
    public async Task<IActionResult> AddItem(Guid id, [FromBody] AddPlaylistItemRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var playlist = await dbContext.Playlists.Include(p => p.Items).FirstOrDefaultAsync(p => p.Id == id && p.UserId == userId, ct);
        if (playlist is null) return NotFound("Playlist not found or unauthorized.");

        var exists = playlist.Items.Any(i => i.VideoId == request.VideoId);
        if (exists) return Conflict("Video already in playlist.");

        var item = new PlaylistItem
        {
            PlaylistId = id,
            VideoId = request.VideoId,
            Position = playlist.Items.Count + 1,
            AddedAt = DateTime.UtcNow
        };

        dbContext.PlaylistItems.Add(item);
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { item.Id, item.PlaylistId, item.VideoId, item.Position });
    }

    [HttpDelete("{id:guid}/items/{videoId:guid}")]
    public async Task<IActionResult> RemoveItem(Guid id, Guid videoId, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var playlist = await dbContext.Playlists.FirstOrDefaultAsync(p => p.Id == id && p.UserId == userId, ct);
        if (playlist is null) return NotFound("Playlist not found or unauthorized.");

        var item = await dbContext.PlaylistItems.FirstOrDefaultAsync(i => i.PlaylistId == id && i.VideoId == videoId, ct);
        if (item is null) return NotFound("Item not found.");

        dbContext.PlaylistItems.Remove(item);
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { message = "Item removed from playlist." });
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}
