using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using VoiceTranslator.Api.Services;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Application.Services;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public sealed class FeedController(
    IApplicationDbContext dbContext,
    RecommendationEngine recommendationEngine) : ControllerBase
{
    [HttpGet("home")]
    public async Task<IActionResult> GetHomeFeed(CancellationToken ct = default)
    {
        var currentUserId = GetUserId();

        // 1. Live Now
        var liveStreams = await dbContext.LiveStreams
            .AsNoTracking()
            .Where(l => l.Status == "Live")
            .Include(l => l.HostUser)
            .Include(l => l.Channel)
            .OrderByDescending(l => l.ViewersCount)
            .Take(5)
            .Select(l => new LiveStreamDto(
                l.Id, l.ChannelId, l.HostUserId,
                l.HostUser != null ? l.HostUser.DisplayName : "Host",
                l.HostUser != null ? (l.HostUser.AvatarUrl ?? "https://i.pravatar.cc/150?img=8") : "https://i.pravatar.cc/150?img=8",
                l.Channel != null ? l.Channel.Name : null,
                l.Channel != null ? l.Channel.AvatarUrl : null,
                l.Channel != null ? l.Channel.SubscribersCount : 0,
                l.Title, l.Description, l.Category,
                l.ThumbnailUrl ?? "https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&w=800&q=80",
                l.StreamKey, l.Status, l.Visibility, l.SpeakingLanguage, l.TranslatedLanguagesJson,
                l.EnableChat, l.AllowComments, l.SaveReplay, l.ReplayVideoUrl,
                l.ViewersCount, l.LikesCount, l.StartedAt, l.EndedAt
            ))
            .ToListAsync(ct);

        // 2. Trending Shorts
        var trendingShorts = await dbContext.VideoItems
            .AsNoTracking()
            .Where(v => v.VideoType.ToLower() == "quick" && v.Privacy.ToLower() == "public")
            .Include(v => v.Author)
            .OrderByDescending(v => v.LikesCount + v.ViewsCount)
            .Take(8)
            .Select(v => new QuickVideoDto(
                v.Id, v.AuthorId, v.ChannelId,
                v.Author != null ? v.Author.DisplayName : "Creator",
                v.Author != null ? (v.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
                null, null, v.Title, v.Description, v.Category, v.VideoUrl, v.ThumbnailUrl, v.Duration,
                v.OriginalLanguage ?? "bn", v.ViewsCount, v.LikesCount, v.CommentsCount, v.SharesCount,
                false, false, false, v.CreatedAt
            ))
            .ToListAsync(ct);

        // 3. Following & Friends Posts
        List<PostDto> followingPosts = [];
        if (currentUserId != Guid.Empty)
        {
            var followingIds = await dbContext.UserFollowers
                .Where(f => f.FollowerUserId == currentUserId)
                .Select(f => f.FollowingUserId)
                .ToListAsync(ct);

            var friendIds = await dbContext.FriendRequests
                .Where(f => f.Status == "Accepted" && (f.SenderUserId == currentUserId || f.ReceiverUserId == currentUserId))
                .Select(f => f.SenderUserId == currentUserId ? f.ReceiverUserId : f.SenderUserId)
                .ToListAsync(ct);

            followingPosts = await dbContext.ChannelPosts
                .AsNoTracking()
                .Where(p =>
                    (followingIds.Contains(p.AuthorId) && (p.Privacy.ToLower() == "public" || p.Privacy.ToLower() == "followers")) ||
                    (friendIds.Contains(p.AuthorId) && (p.Privacy.ToLower() == "public" || p.Privacy.ToLower() == "friends")))
                .Include(p => p.Author)
                .Include(p => p.Channel)
                .OrderByDescending(p => p.CreatedAt)
                .Take(6)
                .Select(p => new PostDto(
                    p.Id, p.ChannelId, p.AuthorId,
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
                    p.PostType, p.PollDataJson, p.LocationName,
                    p.Privacy, p.FilterConfig ?? "Original", p.OriginalLanguage ?? "en",
                    p.LikesCount, p.CommentsCount, p.SharesCount, null, false, p.CreatedAt, p.ViewsCount
                ))
                .ToListAsync(ct);
        }

        // 4. Latest Posts
        var latestPosts = await dbContext.ChannelPosts
            .AsNoTracking()
            .Where(p => p.Privacy.ToLower() == "public")
            .Include(p => p.Author)
            .Include(p => p.Channel)
            .OrderByDescending(p => p.CreatedAt)
            .Take(10)
            .Select(p => new PostDto(
                p.Id, p.ChannelId, p.AuthorId,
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
                p.PostType, p.PollDataJson, p.LocationName,
                p.Privacy, p.FilterConfig ?? "Original", p.OriginalLanguage ?? "en",
                p.LikesCount, p.CommentsCount, p.SharesCount, null, false, p.CreatedAt, p.ViewsCount
            ))
            .ToListAsync(ct);

        // 5. Recommended Full Videos
        var recommendedList = await recommendationEngine.GetRecommendedVideosAsync(currentUserId != Guid.Empty ? currentUserId : null, 10, ct);
        var recommendedVideos = recommendedList.Select(v => new FullVideoDto(
            v.Id, v.AuthorId, v.ChannelId,
            v.Author != null ? v.Author.DisplayName : "Creator",
            v.Author != null ? (v.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
            v.Channel != null ? v.Channel.Name : "Channel",
            v.Channel != null ? v.Channel.Handle : "@channel",
            v.Title, v.Description, v.Category, v.VideoUrl, v.ThumbnailUrl, v.Duration,
            v.Privacy, v.OriginalLanguage ?? "bn", v.QualityLevelsJson, v.CaptionsJson,
            v.ViewsCount, v.LikesCount, v.CommentsCount, v.SharesCount, false, false, false, v.CreatedAt, null
        )).ToList();

        // 6. For You Shorts
        var forYouShorts = await recommendationEngine.GetRecommendedShortsAsync(currentUserId != Guid.Empty ? currentUserId : null, 10, ct);
        var forYouDtos = forYouShorts.Select(v => new QuickVideoDto(
            v.Id, v.AuthorId, v.ChannelId,
            v.Author != null ? v.Author.DisplayName : "Creator",
            v.Author != null ? (v.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
            null, null, v.Title, v.Description, v.Category, v.VideoUrl, v.ThumbnailUrl, v.Duration,
            v.OriginalLanguage ?? "bn", v.ViewsCount, v.LikesCount, v.CommentsCount, v.SharesCount,
            false, false, false, v.CreatedAt
        )).ToList();

        var cache = HttpContext?.RequestServices.GetService<IMemoryCache>();
        var sanitizedFollowing = await InlineMediaSanitizer.SanitizePostDtosAsync(dbContext, cache, Request, followingPosts, ct);
        var sanitizedLatest = await InlineMediaSanitizer.SanitizePostDtosAsync(dbContext, cache, Request, latestPosts, ct);

        var feed = new HomeFeedDto(
            liveStreams,
            trendingShorts,
            sanitizedFollowing,
            sanitizedLatest,
            recommendedVideos,
            forYouDtos
        );

        return Ok(feed);
    }

    [HttpGet("trending")]
    public async Task<IActionResult> GetTrending(CancellationToken ct = default)
    {
        var trendingHashtags = await dbContext.Hashtags
            .AsNoTracking()
            .OrderByDescending(h => h.UsageCount)
            .Take(10)
            .Select(h => new { h.Tag, h.UsageCount })
            .ToListAsync(ct);

        var topShorts = await dbContext.VideoItems
            .AsNoTracking()
            .Where(v => v.VideoType == "Quick")
            .OrderByDescending(v => v.ViewsCount + (v.LikesCount * 3))
            .Take(6)
            .ToListAsync(ct);

        var topPosts = await dbContext.ChannelPosts
            .AsNoTracking()
            .Include(p => p.Author)
            .OrderByDescending(p => p.LikesCount + p.CommentsCount)
            .Take(6)
            .ToListAsync(ct);

        return Ok(new { trendingHashtags, topShorts, topPosts });
    }

    [HttpGet("stories")]
    public async Task<IActionResult> GetStories(CancellationToken ct = default)
    {
        var now = DateTimeOffset.UtcNow;
        var stories = await dbContext.UserStories
            .AsNoTracking()
            .Where(s => s.ExpiresAt > now)
            .OrderByDescending(s => s.CreatedAt)
            .Take(25)
            .Select(s => new UserStoryDto(
                s.Id,
                s.AuthorId,
                s.AuthorName,
                s.AuthorAvatar,
                s.MediaUrl,
                s.MediaType,
                s.MusicTitle,
                s.MusicArtist,
                s.Caption,
                s.DurationSeconds,
                s.ViewsCount,
                s.CreatedAt,
                s.ExpiresAt
            ))
            .ToListAsync(ct);

        return Ok(stories);
    }

    [HttpPost("stories")]
    [Authorize]
    public async Task<IActionResult> CreateStory([FromBody] CreateStoryRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        if (userId == Guid.Empty) return Unauthorized();

        if (string.IsNullOrWhiteSpace(request.MediaUrl))
            return BadRequest(new { Message = "MediaUrl is required." });

        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);

        var story = new UserStory
        {
            AuthorId = userId,
            AuthorName = user?.DisplayName ?? "Creator",
            AuthorAvatar = user?.AvatarUrl ?? "https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150",
            MediaUrl = request.MediaUrl,
            MediaType = string.IsNullOrWhiteSpace(request.MediaType) ? "image" : request.MediaType,
            MusicTitle = request.MusicTitle,
            MusicArtist = request.MusicArtist,
            Caption = request.Caption,
            DurationSeconds = request.DurationSeconds ?? 5,
            ViewsCount = 0,
            CreatedAt = DateTimeOffset.UtcNow,
            ExpiresAt = DateTimeOffset.UtcNow.AddHours(24)
        };

        dbContext.UserStories.Add(story);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new UserStoryDto(
            story.Id,
            story.AuthorId,
            story.AuthorName,
            story.AuthorAvatar,
            story.MediaUrl,
            story.MediaType,
            story.MusicTitle,
            story.MusicArtist,
            story.Caption,
            story.DurationSeconds,
            story.ViewsCount,
            story.CreatedAt,
            story.ExpiresAt
        ));
    }

    [HttpPost("stories/{id:guid}/view")]
    [AllowAnonymous]
    public async Task<IActionResult> IncrementStoryView(Guid id, CancellationToken ct = default)
    {
        var story = await dbContext.UserStories.FirstOrDefaultAsync(s => s.Id == id, ct);
        if (story is null) return NotFound(new { Message = "Story not found." });

        story.ViewsCount++;
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { storyId = story.Id, viewsCount = story.ViewsCount });
    }

    [HttpPost("stories/{id:guid}/like")]
    [Authorize]
    public async Task<IActionResult> ToggleStoryLike(Guid id, [FromQuery] string? reactionType = null, CancellationToken ct = default)
    {
        var userId = GetUserId();
        if (userId == Guid.Empty) return Unauthorized();

        var storyExists = await dbContext.UserStories.AnyAsync(s => s.Id == id, ct);
        if (!storyExists) return NotFound(new { Message = "Story not found." });

        var existing = await dbContext.StoryReactions
            .FirstOrDefaultAsync(r => r.StoryId == id && r.UserId == userId, ct);

        bool liked;
        if (existing is not null)
        {
            dbContext.StoryReactions.Remove(existing);
            liked = false;
        }
        else
        {
            dbContext.StoryReactions.Add(new StoryReaction
            {
                StoryId = id,
                UserId = userId,
                ReactionType = string.IsNullOrWhiteSpace(reactionType) ? "Heart" : reactionType.Trim(),
                CreatedAt = DateTimeOffset.UtcNow
            });
            liked = true;
        }

        await dbContext.SaveChangesAsync(ct);
        var likesCount = await dbContext.StoryReactions.CountAsync(r => r.StoryId == id, ct);

        return Ok(new { liked, likesCount });
    }

    [HttpPost("stories/{id:guid}/reply")]
    [Authorize]
    public async Task<IActionResult> ReplyToStory(Guid id, [FromBody] StoryReplyRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        if (userId == Guid.Empty) return Unauthorized();

        var text = !string.IsNullOrWhiteSpace(request.Message) ? request.Message : request.Content;
        if (string.IsNullOrWhiteSpace(text))
            return BadRequest(new { Message = "Message is required." });

        var storyExists = await dbContext.UserStories.AnyAsync(s => s.Id == id, ct);
        if (!storyExists) return NotFound(new { Message = "Story not found." });

        var reply = new StoryReply
        {
            StoryId = id,
            SenderUserId = userId,
            Message = text.Trim(),
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.StoryReplies.Add(reply);
        await dbContext.SaveChangesAsync(ct);

        var sender = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);

        return Ok(new
        {
            reply.Id,
            reply.StoryId,
            reply.SenderUserId,
            SenderName = sender?.DisplayName ?? "User",
            SenderAvatar = sender?.AvatarUrl ?? "https://i.pravatar.cc/150?img=8",
            reply.Message,
            reply.CreatedAt
        });
    }

    [HttpGet("stories/{id:guid}/replies")]
    [AllowAnonymous]
    public async Task<IActionResult> GetStoryReplies(Guid id, CancellationToken ct = default)
    {
        var storyExists = await dbContext.UserStories.AnyAsync(s => s.Id == id, ct);
        if (!storyExists) return NotFound(new { Message = "Story not found." });

        var replies = await dbContext.StoryReplies
            .AsNoTracking()
            .Where(r => r.StoryId == id)
            .Include(r => r.SenderUser)
            .OrderBy(r => r.CreatedAt)
            .Select(r => new
            {
                r.Id,
                r.StoryId,
                r.SenderUserId,
                SenderName = r.SenderUser != null ? r.SenderUser.DisplayName : "User",
                SenderAvatar = r.SenderUser != null ? (r.SenderUser.AvatarUrl ?? "https://i.pravatar.cc/150?img=8") : "https://i.pravatar.cc/150?img=8",
                r.Message,
                r.CreatedAt
            })
            .ToListAsync(ct);

        return Ok(replies);
    }

    [HttpGet("notes")]
    public async Task<IActionResult> GetUserNotes(CancellationToken ct = default)
    {
        var now = DateTimeOffset.UtcNow;
        var notes = await dbContext.UserNotes
            .AsNoTracking()
            .Where(n => n.ExpiresAt > now)
            .OrderByDescending(n => n.CreatedAt)
            .Take(25)
            .Select(n => new UserNoteDto(
                n.Id,
                n.UserId,
                n.UserName,
                n.UserAvatar,
                n.NoteText,
                n.EmojiTag,
                n.CreatedAt,
                n.ExpiresAt
            ))
            .ToListAsync(ct);

        return Ok(notes);
    }

    [HttpPost("notes")]
    [Authorize]
    public async Task<IActionResult> SetUserNote([FromBody] SetUserNoteRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        if (userId == Guid.Empty) return Unauthorized();

        if (string.IsNullOrWhiteSpace(request.NoteText))
            return BadRequest(new { Message = "NoteText is required." });

        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);

        var existingNote = await dbContext.UserNotes.FirstOrDefaultAsync(n => n.UserId == userId, ct);
        if (existingNote != null)
        {
            if (user != null)
            {
                existingNote.UserName = user.DisplayName;
                if (!string.IsNullOrWhiteSpace(user.AvatarUrl))
                    existingNote.UserAvatar = user.AvatarUrl;
            }
            existingNote.NoteText = request.NoteText.Trim();
            existingNote.EmojiTag = request.EmojiTag;
            existingNote.CreatedAt = DateTimeOffset.UtcNow;
            existingNote.ExpiresAt = DateTimeOffset.UtcNow.AddHours(24);
            await dbContext.SaveChangesAsync(ct);

            return Ok(new UserNoteDto(
                existingNote.Id,
                existingNote.UserId,
                existingNote.UserName,
                existingNote.UserAvatar,
                existingNote.NoteText,
                existingNote.EmojiTag,
                existingNote.CreatedAt,
                existingNote.ExpiresAt
            ));
        }

        var newNote = new UserNote
        {
            UserId = userId,
            UserName = user?.DisplayName ?? "User",
            UserAvatar = user?.AvatarUrl ?? "https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150",
            NoteText = request.NoteText.Trim(),
            EmojiTag = request.EmojiTag,
            CreatedAt = DateTimeOffset.UtcNow,
            ExpiresAt = DateTimeOffset.UtcNow.AddHours(24)
        };

        dbContext.UserNotes.Add(newNote);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new UserNoteDto(
            newNote.Id,
            newNote.UserId,
            newNote.UserName,
            newNote.UserAvatar,
            newNote.NoteText,
            newNote.EmojiTag,
            newNote.CreatedAt,
            newNote.ExpiresAt
        ));
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

public sealed record StoryReplyRequest(string? Message, string? Content = null);
