using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text.Json;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using VoiceTranslator.Api.Services;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class PostsController(
    IApplicationDbContext dbContext,
    ITranslationService translationService) : ControllerBase
{
    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> GetPosts(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        [FromQuery] string? filter = null,
        CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var query = dbContext.ChannelPosts.AsNoTracking().AsQueryable();

        // Privacy enforcement
        if (currentUserId == Guid.Empty)
        {
            query = query.Where(p => p.Privacy.ToLower() == "public");
        }
        else
        {
            var followedUserIds = await dbContext.UserFollowers
                .Where(f => f.FollowerUserId == currentUserId)
                .Select(f => f.FollowingUserId)
                .ToListAsync(ct);

            var friendIds = await dbContext.FriendRequests
                .Where(f => f.Status == "Accepted" && (f.SenderUserId == currentUserId || f.ReceiverUserId == currentUserId))
                .Select(f => f.SenderUserId == currentUserId ? f.ReceiverUserId : f.SenderUserId)
                .ToListAsync(ct);

            query = query.Where(p =>
                p.Privacy.ToLower() == "public" ||
                p.AuthorId == currentUserId ||
                (p.Privacy.ToLower() == "followers" && followedUserIds.Contains(p.AuthorId)) ||
                (p.Privacy.ToLower() == "friends" && friendIds.Contains(p.AuthorId)));
        }

        var posts = await query
            .Include(p => p.Author)
            .Include(p => p.Channel)
            .OrderByDescending(p => p.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(p => new PostDto(
                p.Id,
                p.ChannelId,
                p.AuthorId,
                p.Author != null ? p.Author.DisplayName : "Creator",
                p.Author != null ? (p.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
                p.Channel != null ? p.Channel.Name : null,
                p.Channel != null ? p.Channel.Handle : null,
                p.Channel != null ? p.Channel.AvatarUrl : null,
                p.Content,
                p.ImageUrl != null && p.ImageUrl.Length > InlineMediaSanitizer.InlineThresholdChars && p.ImageUrl.StartsWith("data:")
                    ? InlineMediaSanitizer.InlineImageSentinel
                    : p.ImageUrl,
                p.MediaUrlsJson != null && p.MediaUrlsJson.Length > InlineMediaSanitizer.InlineThresholdChars && p.MediaUrlsJson.Contains("data:")
                    ? InlineMediaSanitizer.InlineMediaSentinel
                    : p.MediaUrlsJson,
                p.PostType,
                p.PollDataJson,
                p.LocationName,
                p.Privacy,
                p.FilterConfig ?? "Original",
                p.OriginalLanguage ?? "en",
                p.LikesCount,
                p.CommentsCount,
                p.SharesCount,
                currentUserId != Guid.Empty
                    ? dbContext.PostReactions.Where(r => r.PostId == p.Id && r.UserId == currentUserId).Select(r => r.ReactionType).FirstOrDefault()
                    : null,
                currentUserId != Guid.Empty && dbContext.SavedContents.Any(s => s.UserId == currentUserId && s.ContentType == "Post" && s.ContentId == p.Id),
                p.CreatedAt,
                p.ViewsCount
            ))
            .ToListAsync(ct);

        var cache = HttpContext?.RequestServices.GetService<IMemoryCache>();
        var sanitized = await InlineMediaSanitizer.SanitizePostDtosAsync(dbContext, cache, Request, posts, ct);

        return Ok(sanitized);
    }

    [HttpGet("{id:guid}/media/{slot}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetPostMedia(Guid id, string slot, CancellationToken ct = default)
    {
        var post = await dbContext.ChannelPosts
            .AsNoTracking()
            .Where(p => p.Id == id)
            .Select(p => new { p.ImageUrl, p.MediaUrlsJson })
            .FirstOrDefaultAsync(ct);

        if (post is null) return NotFound();

        string? dataUri = null;
        if (string.Equals(slot, "image", StringComparison.OrdinalIgnoreCase))
        {
            dataUri = post.ImageUrl;
        }
        else if (int.TryParse(slot, out var index) && index >= 0 && !string.IsNullOrWhiteSpace(post.MediaUrlsJson))
        {
            try
            {
                var items = JsonSerializer.Deserialize<List<string>>(post.MediaUrlsJson);
                if (items != null && index < items.Count)
                {
                    dataUri = items[index];
                }
            }
            catch
            {
                if (index == 0) dataUri = post.MediaUrlsJson;
            }
        }

        if (InlineMediaSanitizer.TryDecodeDataUri(dataUri, out var bytes, out var contentType))
        {
            Response.Headers.CacheControl = "public, max-age=86400";
            return File(bytes, contentType, enableRangeProcessing: true);
        }

        return NotFound();
    }

    [HttpGet("{id:guid}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetPostById(Guid id, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var post = await dbContext.ChannelPosts
            .AsNoTracking()
            .Include(p => p.Author)
            .Include(p => p.Channel)
            .FirstOrDefaultAsync(p => p.Id == id, ct);

        if (post is null) return NotFound("Post was not found.");

        var dto = new PostDto(
            post.Id,
            post.ChannelId,
            post.AuthorId,
            post.Author != null ? post.Author.DisplayName : "Creator",
            post.Author != null ? (post.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
            post.Channel != null ? post.Channel.Name : null,
            post.Channel != null ? post.Channel.Handle : null,
            post.Channel != null ? post.Channel.AvatarUrl : null,
            post.Content,
            post.ImageUrl,
            post.MediaUrlsJson,
            post.PostType,
            post.PollDataJson,
            post.LocationName,
            post.Privacy,
            post.FilterConfig ?? "Original",
            post.OriginalLanguage ?? "en",
            post.LikesCount,
            post.CommentsCount,
            post.SharesCount,
            currentUserId != Guid.Empty
                ? await dbContext.PostReactions.Where(r => r.PostId == post.Id && r.UserId == currentUserId).Select(r => r.ReactionType).FirstOrDefaultAsync(ct)
                : null,
            currentUserId != Guid.Empty && await dbContext.SavedContents.AnyAsync(s => s.UserId == currentUserId && s.ContentType == "Post" && s.ContentId == post.Id, ct),
            post.CreatedAt,
            post.ViewsCount
        );

        return Ok(dto);
    }

    [HttpPost]
    public async Task<IActionResult> CreatePost([FromBody] CreatePostRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Content)
            && string.IsNullOrWhiteSpace(request.ImageUrl)
            && string.IsNullOrWhiteSpace(request.MediaUrlsJson)
            && string.IsNullOrWhiteSpace(request.PollDataJson))
            return BadRequest("Post must contain text, photo, video, or poll.");

        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user is null) return Unauthorized();

        Channel? channel = null;
        if (request.ChannelId.HasValue)
        {
            channel = await dbContext.Channels.FirstOrDefaultAsync(c => c.Id == request.ChannelId.Value && c.UserId == userId, ct);
        }

        var normalizedPollJson = string.IsNullOrWhiteSpace(request.PollDataJson) ? null : request.PollDataJson.Trim();

        var post = new ChannelPost
        {
            AuthorId = userId,
            ChannelId = channel?.Id,
            Content = request.Content?.Trim() ?? string.Empty,
            ImageUrl = request.ImageUrl,
            MediaUrlsJson = request.MediaUrlsJson,
            PostType = !string.IsNullOrWhiteSpace(request.PostType)
                ? request.PostType
                : (!string.IsNullOrWhiteSpace(request.ImageUrl) ? "Image" : (normalizedPollJson != null ? "Poll" : "Text")),
            PollDataJson = normalizedPollJson,
            LocationName = request.LocationName,
            Privacy = request.Privacy ?? (channel != null ? "Public" : "Public"),
            FilterConfig = request.FilterConfig ?? "Original",
            OriginalLanguage = request.OriginalLanguage ?? user.PreferredSourceLanguage,
            LikesCount = 0,
            CommentsCount = 0,
            SharesCount = 0,
            ViewsCount = 0,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.ChannelPosts.Add(post);
        user.PostsCount++;
        await dbContext.SaveChangesAsync(ct);

        // Extract hashtags and save to database
        await ProcessHashtagsAsync(post.Id, post.Content, "Post", ct);

        return Ok(new PostDto(
            post.Id,
            post.ChannelId,
            post.AuthorId,
            user.DisplayName,
            user.AvatarUrl ?? "https://i.pravatar.cc/150?img=3",
            channel?.Name,
            channel?.Handle,
            channel?.AvatarUrl,
            post.Content,
            post.ImageUrl,
            post.MediaUrlsJson,
            post.PostType,
            post.PollDataJson,
            post.LocationName,
            post.Privacy,
            post.FilterConfig,
            post.OriginalLanguage,
            0, 0, 0, null, false,
            post.CreatedAt,
            post.ViewsCount
        ));
    }

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> EditPost(Guid id, [FromBody] CreatePostRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var post = await dbContext.ChannelPosts
            .Include(p => p.Author)
            .Include(p => p.Channel)
            .FirstOrDefaultAsync(p => p.Id == id && p.AuthorId == userId, ct);
        if (post is null) return NotFound("Post not found or unauthorized.");

        if (!string.IsNullOrWhiteSpace(request.Content)) post.Content = request.Content.Trim();
        if (request.ImageUrl != null) post.ImageUrl = request.ImageUrl;
        if (request.MediaUrlsJson != null) post.MediaUrlsJson = request.MediaUrlsJson;
        if (request.PollDataJson != null) post.PollDataJson = string.IsNullOrWhiteSpace(request.PollDataJson) ? null : request.PollDataJson.Trim();
        if (request.LocationName != null) post.LocationName = request.LocationName;
        if (request.PostType != null) post.PostType = request.PostType;
        if (request.FilterConfig != null) post.FilterConfig = request.FilterConfig;
        if (request.Privacy != null) post.Privacy = request.Privacy;
        post.UpdatedAt = DateTime.UtcNow;

        await dbContext.SaveChangesAsync(ct);
        InlineMediaSanitizer.InvalidatePostMediaCache(HttpContext?.RequestServices.GetService<IMemoryCache>(), Request, post.Id);

        var userReaction = await dbContext.PostReactions
            .Where(r => r.PostId == post.Id && r.UserId == userId)
            .Select(r => r.ReactionType)
            .FirstOrDefaultAsync(ct);
        var isSaved = await dbContext.SavedContents
            .AnyAsync(s => s.UserId == userId && s.ContentType == "Post" && s.ContentId == post.Id, ct);

        return Ok(new PostDto(
            post.Id,
            post.ChannelId,
            post.AuthorId,
            post.Author != null ? post.Author.DisplayName : "Creator",
            post.Author != null ? (post.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
            post.Channel != null ? post.Channel.Name : null,
            post.Channel != null ? post.Channel.Handle : null,
            post.Channel != null ? post.Channel.AvatarUrl : null,
            post.Content,
            post.ImageUrl,
            post.MediaUrlsJson,
            post.PostType,
            post.PollDataJson,
            post.LocationName,
            post.Privacy,
            post.FilterConfig ?? "Original",
            post.OriginalLanguage ?? "en",
            post.LikesCount,
            post.CommentsCount,
            post.SharesCount,
            userReaction,
            isSaved,
            post.CreatedAt,
            post.ViewsCount
        ));
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> DeletePost(Guid id, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var post = await dbContext.ChannelPosts.FirstOrDefaultAsync(p => p.Id == id && p.AuthorId == userId, ct);
        if (post is null) return NotFound("Post not found or unauthorized.");

        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user != null && user.PostsCount > 0)
        {
            user.PostsCount--;
        }

        dbContext.ChannelPosts.Remove(post);
        await dbContext.SaveChangesAsync(ct);
        InlineMediaSanitizer.InvalidatePostMediaCache(HttpContext?.RequestServices.GetService<IMemoryCache>(), Request, id);
        return Ok(new { message = "Post deleted successfully." });
    }

    [HttpPost("{id:guid}/reactions")]
    public async Task<IActionResult> ToggleReaction(Guid id, [FromBody] PostReactionRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var post = await dbContext.ChannelPosts.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (post is null) return NotFound("Post not found.");

        var reactionType = string.IsNullOrWhiteSpace(request.ReactionType) ? "Like" : request.ReactionType.Trim();
        var existing = await dbContext.PostReactions.FirstOrDefaultAsync(r => r.PostId == id && r.UserId == userId, ct);

        if (existing is not null)
        {
            if (existing.ReactionType.Equals(reactionType, StringComparison.OrdinalIgnoreCase))
            {
                // Remove reaction
                dbContext.PostReactions.Remove(existing);
                post.LikesCount = Math.Max(0, post.LikesCount - 1);
                await dbContext.SaveChangesAsync(ct);
                return Ok(new { post.Id, LikesCount = post.LikesCount, UserReaction = (string?)null });
            }
            else
            {
                // Change reaction
                existing.ReactionType = reactionType;
                await dbContext.SaveChangesAsync(ct);
                return Ok(new { post.Id, LikesCount = post.LikesCount, UserReaction = reactionType });
            }
        }

        // Add new reaction
        var reaction = new PostReaction
        {
            PostId = id,
            UserId = userId,
            ReactionType = reactionType,
            CreatedAt = DateTime.UtcNow
        };
        dbContext.PostReactions.Add(reaction);
        post.LikesCount++;

        // Notify post author if not self
        if (post.AuthorId != userId)
        {
            dbContext.Notifications.Add(new NotificationItem
            {
                UserId = post.AuthorId,
                ActorUserId = userId,
                Type = "Like",
                Category = "Social",
                Title = "New Reaction",
                Body = $"Someone reacted {reactionType} to your post.",
                TargetType = "Post",
                TargetId = post.Id,
                DeepLinkUrl = $"/posts/{post.Id}",
                CreatedAt = DateTime.UtcNow
            });
        }

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { post.Id, LikesCount = post.LikesCount, UserReaction = reactionType });
    }

    [HttpGet("{id:guid}/comments")]
    [AllowAnonymous]
    public async Task<IActionResult> GetComments(Guid id, [FromQuery] string sort = "Newest", CancellationToken ct = default)
    {
        var query = dbContext.PostComments
            .AsNoTracking()
            .Where(c => c.PostId == id)
            .Include(c => c.User)
            .Include(c => c.Replies)
            .ThenInclude(r => r.User)
            .AsQueryable();

        if (sort.Equals("Top", StringComparison.OrdinalIgnoreCase))
        {
            query = query.OrderByDescending(c => c.LikesCount).ThenByDescending(c => c.CreatedAt);
        }
        else
        {
            query = query.OrderByDescending(c => c.CreatedAt);
        }

        var comments = await query.Select(c => new PostCommentDto(
            c.Id,
            c.PostId,
            c.UserId,
            c.User != null ? c.User.DisplayName : "User",
            c.User != null ? (c.User.AvatarUrl ?? "https://i.pravatar.cc/150?img=8") : "https://i.pravatar.cc/150?img=8",
            c.Content,
            c.LikesCount,
            c.Replies.Count,
            c.CreatedAt,
            c.Replies.OrderBy(r => r.CreatedAt).Select(r => new CommentReplyDto(
                r.Id,
                r.CommentId,
                r.UserId,
                r.User != null ? r.User.DisplayName : "User",
                r.User != null ? (r.User.AvatarUrl ?? "https://i.pravatar.cc/150?img=5") : "https://i.pravatar.cc/150?img=5",
                r.Content,
                r.LikesCount,
                r.CreatedAt
            )).ToList()
        )).ToListAsync(ct);

        return Ok(comments);
    }

    [HttpPost("{id:guid}/comments")]
    public async Task<IActionResult> AddComment(Guid id, [FromBody] AddCommentRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Content)) return BadRequest("Comment content is required.");

        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        var post = await dbContext.ChannelPosts.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (post is null) return NotFound("Post not found.");

        var comment = new PostComment
        {
            PostId = id,
            UserId = userId,
            Content = request.Content.Trim(),
            LikesCount = 0,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.PostComments.Add(comment);
        post.CommentsCount++;

        if (post.AuthorId != userId)
        {
            dbContext.Notifications.Add(new NotificationItem
            {
                UserId = post.AuthorId,
                ActorUserId = userId,
                Type = "Comment",
                Category = "Social",
                Title = "New Comment",
                Body = $"{user?.DisplayName ?? "Someone"} commented on your post: \"{comment.Content}\"",
                TargetType = "Post",
                TargetId = post.Id,
                DeepLinkUrl = $"/posts/{post.Id}",
                CreatedAt = DateTime.UtcNow
            });
        }

        await dbContext.SaveChangesAsync(ct);

        return Ok(new PostCommentDto(
            comment.Id,
            comment.PostId,
            comment.UserId,
            user?.DisplayName ?? "You",
            user?.AvatarUrl ?? "https://i.pravatar.cc/150?img=8",
            comment.Content,
            0,
            0,
            comment.CreatedAt,
            []
        ));
    }

    [HttpPost("{id:guid}/comments/{commentId:guid}/replies")]
    public async Task<IActionResult> AddReply(Guid id, Guid commentId, [FromBody] AddReplyRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Content)) return BadRequest("Reply content is required.");

        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        var comment = await dbContext.PostComments.FirstOrDefaultAsync(c => c.Id == commentId && c.PostId == id, ct);
        if (comment is null) return NotFound("Comment not found.");

        var reply = new CommentReply
        {
            CommentId = commentId,
            UserId = userId,
            Content = request.Content.Trim(),
            LikesCount = 0,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.CommentReplies.Add(reply);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new CommentReplyDto(
            reply.Id,
            reply.CommentId,
            reply.UserId,
            user?.DisplayName ?? "You",
            user?.AvatarUrl ?? "https://i.pravatar.cc/150?img=5",
            reply.Content,
            0,
            reply.CreatedAt
        ));
    }

    [HttpPost("{id:guid}/view")]
    [AllowAnonymous]
    public async Task<IActionResult> IncrementView(Guid id, CancellationToken ct = default)
    {
        var post = await dbContext.ChannelPosts.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (post is null) return NotFound("Post not found.");

        post.ViewsCount++;
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { postId = post.Id, viewsCount = post.ViewsCount });
    }

    [HttpPost("{id:guid}/share")]
    public async Task<IActionResult> SharePost(Guid id, CancellationToken ct = default)
    {
        var post = await dbContext.ChannelPosts.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (post is null) return NotFound("Post not found.");

        post.SharesCount++;
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { post.Id, post.SharesCount });
    }

    [HttpPost("{id:guid}/translate")]
    [AllowAnonymous]
    public async Task<IActionResult> TranslatePost(Guid id, [FromQuery] string targetLang = "en", CancellationToken ct = default)
    {
        var post = await dbContext.ChannelPosts.AsNoTracking().FirstOrDefaultAsync(p => p.Id == id, ct);
        if (post is null) return NotFound("Post not found.");

        var srcLang = post.OriginalLanguage ?? "bn";
        var translatedText = await translationService.TranslateAsync(post.Content, srcLang, targetLang, ct);

        return Ok(new
        {
            post.Id,
            OriginalText = post.Content,
            SourceLanguage = srcLang,
            TargetLanguage = targetLang,
            TranslatedText = translatedText
        });
    }

    private async Task ProcessHashtagsAsync(Guid contentId, string text, string contentType, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(text)) return;

        var tags = text.Split(' ', StringSplitOptions.RemoveEmptyEntries)
            .Where(w => w.StartsWith('#') && w.Length > 1)
            .Select(w => w.TrimStart('#').Trim().ToLowerInvariant())
            .Distinct();

        foreach (var tag in tags)
        {
            var hashtag = await dbContext.Hashtags.FirstOrDefaultAsync(h => h.Tag.ToLower() == tag, ct);
            if (hashtag is null)
            {
                hashtag = new Hashtag { Tag = tag, UsageCount = 1, CreatedAt = DateTime.UtcNow, LastUsedAt = DateTime.UtcNow };
                dbContext.Hashtags.Add(hashtag);
                await dbContext.SaveChangesAsync(ct);
            }
            else
            {
                hashtag.UsageCount++;
                hashtag.LastUsedAt = DateTime.UtcNow;
            }

            dbContext.ContentHashtags.Add(new ContentHashtag
            {
                HashtagId = hashtag.Id,
                ContentType = contentType,
                ContentId = contentId,
                CreatedAt = DateTime.UtcNow
            });
        }

        await dbContext.SaveChangesAsync(ct);
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}
