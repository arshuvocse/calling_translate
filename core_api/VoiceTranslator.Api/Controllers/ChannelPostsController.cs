using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Api.Services;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public sealed class ChannelPostsController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetPosts([FromQuery] Guid? channelId = null, CancellationToken ct = default)
    {
        var query = dbContext.ChannelPosts.AsNoTracking().AsQueryable();

        if (channelId.HasValue)
        {
            query = query.Where(x => x.ChannelId == channelId.Value);
        }

        var posts = await query
            .Include(x => x.Author)
            .Include(x => x.Channel)
            .OrderByDescending(x => x.CreatedAt)
            .Take(20)
            .Select(x => new
            {
                x.Id,
                x.ChannelId,
                ChannelName = x.Channel != null ? x.Channel.Name : "Channel",
                AuthorName = x.Author != null ? x.Author.DisplayName : "Creator",
                AuthorAvatar = "https://i.pravatar.cc/150?img=5",
                x.Content,
                x.ImageUrl,
                x.LikesCount,
                x.CreatedAt
            })
            .ToListAsync(ct);

        var sanitized = posts.Select(x => new
        {
            x.Id,
            x.ChannelId,
            x.ChannelName,
            x.AuthorName,
            x.AuthorAvatar,
            x.Content,
            ImageUrl = InlineMediaSanitizer.SanitizePostImageUrl(Request, x.Id, x.ImageUrl),
            x.LikesCount,
            x.CreatedAt
        }).ToList();

        return Ok(sanitized);
    }

    [HttpPost]
    [Authorize]
    public async Task<IActionResult> CreatePost([FromBody] CreateChannelPostRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Content))
            return BadRequest("Post content is required.");

        var userId = GetUserId();
        var channel = await dbContext.Channels.FirstOrDefaultAsync(x => x.UserId == userId, ct);
        var resolvedChannelId = channel?.Id ?? request.ChannelId;
        if (resolvedChannelId is null || resolvedChannelId == Guid.Empty)
            return BadRequest(new { message = "A valid channel is required before creating a channel post." });

        var post = new ChannelPost
        {
            ChannelId = resolvedChannelId.Value,
            AuthorId = userId,
            Content = request.Content.Trim(),
            ImageUrl = request.ImageUrl,
            LikesCount = 0,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.ChannelPosts.Add(post);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new
        {
            post.Id,
            post.ChannelId,
            ChannelName = channel?.Name ?? "My Channel",
            AuthorName = "You",
            AuthorAvatar = "https://i.pravatar.cc/150?img=5",
            post.Content,
            post.ImageUrl,
            post.LikesCount,
            post.CreatedAt
        });
    }

    [HttpPost("{id:guid}/like")]
    public async Task<IActionResult> LikePost(Guid id, CancellationToken ct = default)
    {
        var post = await dbContext.ChannelPosts.FindAsync(new object[] { id }, ct);
        if (post == null) return NotFound();

        post.LikesCount++;
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { post.Id, post.LikesCount });
    }

    [HttpGet("{id:guid}/comments")]
    public async Task<IActionResult> GetPostComments(Guid id, CancellationToken ct = default)
    {
        var comments = await dbContext.PostComments
            .AsNoTracking()
            .Where(x => x.PostId == id)
            .Include(x => x.User)
            .OrderByDescending(x => x.CreatedAt)
            .Select(x => new LegacyPostCommentDto(
                x.Id,
                x.PostId,
                x.Content,
                x.User != null ? x.User.DisplayName : "User",
                x.User != null ? (x.User.AvatarUrl ?? "https://i.pravatar.cc/150") : "https://i.pravatar.cc/150",
                x.CreatedAt
            ))
            .ToListAsync(ct);

        return Ok(comments);
    }

    [HttpPost("{id:guid}/comments")]
    [Authorize]
    public async Task<IActionResult> AddPostComment(Guid id, [FromBody] AddPostCommentRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.CommentText))
            return BadRequest("Comment is required.");

        var post = await dbContext.ChannelPosts.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (post == null) return NotFound("Post not found.");

        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);

        var comment = new PostComment
        {
            Id = Guid.NewGuid(),
            PostId = id,
            UserId = userId,
            Content = request.CommentText.Trim(),
            LikesCount = 0,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.PostComments.Add(comment);
        post.CommentsCount++;
        await dbContext.SaveChangesAsync(ct);

        return Ok(new LegacyPostCommentDto(
            comment.Id,
            comment.PostId,
            comment.Content,
            user?.DisplayName ?? "You",
            user?.AvatarUrl ?? "https://i.pravatar.cc/150?img=8",
            comment.CreatedAt
        ));
    }


    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

public record CreateChannelPostRequest(Guid? ChannelId, string Content, string? ImageUrl);
public record AddPostCommentRequest(string CommentText);
public record LegacyPostCommentDto(Guid Id, Guid PostId, string CommentText, string AuthorName, string AuthorAvatar, DateTime CreatedAt);

