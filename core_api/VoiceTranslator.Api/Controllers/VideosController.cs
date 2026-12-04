using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text.Json;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Application.Services;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public sealed class VideosController(
    IApplicationDbContext dbContext,
    RecommendationEngine recommendationEngine) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetVideos(
        [FromQuery] string? type = null,
        [FromQuery] string? category = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var query = dbContext.VideoItems.AsNoTracking().AsQueryable();

        if (!string.IsNullOrWhiteSpace(type))
        {
            query = query.Where(v => v.VideoType.ToLower() == type.ToLower());
        }

        if (!string.IsNullOrWhiteSpace(category) && !category.Equals("All", StringComparison.OrdinalIgnoreCase) && !category.Equals("For You", StringComparison.OrdinalIgnoreCase))
        {
            query = query.Where(v => v.Category.ToLower() == category.ToLower());
        }

        var videos = await query
            .Include(v => v.Author)
            .Include(v => v.Channel)
            .OrderByDescending(v => v.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(v => new FullVideoDto(
                v.Id,
                v.AuthorId,
                v.ChannelId,
                v.Author != null ? v.Author.DisplayName : "Creator",
                v.Author != null ? (v.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
                v.Channel != null ? v.Channel.Name : "Channel",
                v.Channel != null ? v.Channel.Handle : "@channel",
                v.Title,
                v.Description,
                v.Category,
                v.VideoUrl,
                v.ThumbnailUrl,
                v.Duration,
                v.Privacy,
                v.OriginalLanguage ?? "bn",
                v.QualityLevelsJson,
                v.CaptionsJson,
                v.ViewsCount,
                v.LikesCount,
                v.CommentsCount,
                v.SharesCount,
                currentUserId != Guid.Empty && dbContext.SavedContents.Any(s => s.UserId == currentUserId && s.ContentId == v.Id && s.ContentType == "VideoLike"),
                currentUserId != Guid.Empty && dbContext.SavedContents.Any(s => s.UserId == currentUserId && s.ContentId == v.Id && s.ContentType != "VideoLike"),
                currentUserId != Guid.Empty && v.ChannelId.HasValue && dbContext.ChannelSubscribers.Any(s => s.ChannelId == v.ChannelId.Value && s.SubscriberUserId == currentUserId),
                v.CreatedAt,
                null
            ))
            .ToListAsync(ct);

        return Ok(videos);
    }

    [HttpGet("shorts")]
    public async Task<IActionResult> GetShorts(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var shorts = await dbContext.VideoItems
            .AsNoTracking()
            .Where(v => v.VideoType.ToLower() == "quick" || v.VideoType.ToLower() == "shorts")
            .Include(v => v.Author)
            .Include(v => v.Channel)
            .OrderByDescending(v => v.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(v => new QuickVideoDto(
                v.Id,
                v.AuthorId,
                v.ChannelId,
                v.Author != null ? v.Author.DisplayName : "Creator",
                v.Author != null ? (v.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
                v.Channel != null ? v.Channel.Name : null,
                v.Channel != null ? v.Channel.Handle : null,
                v.Title,
                v.Description,
                v.Category,
                v.VideoUrl,
                v.ThumbnailUrl,
                v.Duration,
                v.OriginalLanguage ?? "bn",
                v.ViewsCount,
                v.LikesCount,
                v.CommentsCount,
                v.SharesCount,
                false,
                currentUserId != Guid.Empty && dbContext.SavedContents.Any(s => s.UserId == currentUserId && s.ContentId == v.Id),
                currentUserId != Guid.Empty && dbContext.UserFollowers.Any(f => f.FollowerUserId == currentUserId && f.FollowingUserId == v.AuthorId),
                v.CreatedAt
            ))
            .ToListAsync(ct);

        return Ok(shorts);
    }

    [HttpGet("recommended")]
    public async Task<IActionResult> GetRecommended([FromQuery] int limit = 20, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var recommended = await recommendationEngine.GetRecommendedVideosAsync(currentUserId != Guid.Empty ? currentUserId : null, limit, ct);

        var dtos = recommended.Select(v => new FullVideoDto(
            v.Id,
            v.AuthorId,
            v.ChannelId,
            v.Author != null ? v.Author.DisplayName : "Creator",
            v.Author != null ? (v.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
            v.Channel != null ? v.Channel.Name : "Channel",
            v.Channel != null ? v.Channel.Handle : "@channel",
            v.Title,
            v.Description,
            v.Category,
            v.VideoUrl,
            v.ThumbnailUrl,
            v.Duration,
            v.Privacy,
            v.OriginalLanguage ?? "bn",
            v.QualityLevelsJson,
            v.CaptionsJson,
            v.ViewsCount,
            v.LikesCount,
            v.CommentsCount,
            v.SharesCount,
            false,
            false,
            false,
            v.CreatedAt,
            null
        )).ToList();

        return Ok(dtos);
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetVideoById(Guid id, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var video = await dbContext.VideoItems
            .Include(v => v.Author)
            .Include(v => v.Channel)
            .Include(v => v.Comments)
            .ThenInclude(c => c.User)
            .FirstOrDefaultAsync(v => v.Id == id, ct);

        if (video == null) return NotFound("Video was not found.");

        video.ViewsCount++;
        await dbContext.SaveChangesAsync(ct);

        var relatedVideos = await dbContext.VideoItems
            .AsNoTracking()
            .Where(v => v.Id != id && v.Category == video.Category && v.VideoType == video.VideoType)
            .Include(v => v.Author)
            .Take(6)
            .Select(v => new FullVideoDto(
                v.Id, v.AuthorId, v.ChannelId,
                v.Author != null ? v.Author.DisplayName : "Creator",
                v.Author != null ? (v.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
                null, null, v.Title, v.Description, v.Category, v.VideoUrl, v.ThumbnailUrl, v.Duration, v.Privacy, v.OriginalLanguage ?? "bn",
                null, null, v.ViewsCount, v.LikesCount, v.CommentsCount, v.SharesCount, false, false, false, v.CreatedAt, null
            ))
            .ToListAsync(ct);

        var isSubscribed = currentUserId != Guid.Empty && video.ChannelId.HasValue && await dbContext.ChannelSubscribers.AnyAsync(s => s.ChannelId == video.ChannelId.Value && s.SubscriberUserId == currentUserId, ct);

        var dto = new FullVideoDto(
            video.Id,
            video.AuthorId,
            video.ChannelId,
            video.Author != null ? video.Author.DisplayName : "Creator",
            video.Author != null ? (video.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
            video.Channel != null ? video.Channel.Name : "Channel",
            video.Channel != null ? video.Channel.Handle : "@channel",
            video.Title,
            video.Description,
            video.Category,
            video.VideoUrl,
            video.ThumbnailUrl,
            video.Duration,
            video.Privacy,
            video.OriginalLanguage ?? "bn",
            video.QualityLevelsJson,
            video.CaptionsJson,
            video.ViewsCount,
            video.LikesCount,
            video.CommentsCount,
            video.SharesCount,
            currentUserId != Guid.Empty && await dbContext.SavedContents.AnyAsync(s => s.UserId == currentUserId && s.ContentId == video.Id && s.ContentType == "VideoLike", ct),
            currentUserId != Guid.Empty && await dbContext.SavedContents.AnyAsync(s => s.UserId == currentUserId && s.ContentId == video.Id && s.ContentType != "VideoLike", ct),
            isSubscribed,
            video.CreatedAt,
            relatedVideos
        );

        return Ok(dto);
    }

    [HttpPost]
    [Authorize]
    public async Task<IActionResult> CreateVideo([FromBody] CreateVideoUploadRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Title)) return BadRequest("Title is required.");

        var userId = GetUserId();
        var author = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (author == null) return Unauthorized();

        Channel? channel = null;
        if (request.ChannelId.HasValue)
        {
            channel = await dbContext.Channels.FirstOrDefaultAsync(c => c.Id == request.ChannelId.Value && c.UserId == userId, ct);
        }

        var video = new VideoItem
        {
            AuthorId = userId,
            ChannelId = channel?.Id,
            Title = request.Title.Trim(),
            Description = request.Description?.Trim(),
            VideoType = request.VideoType ?? "Full",
            Category = request.Category ?? "General",
            VideoUrl = request.VideoUrl ?? string.Empty,
            ThumbnailUrl = request.ThumbnailUrl ?? string.Empty,
            Duration = request.Duration ?? "00:00",
            Privacy = request.Privacy ?? "Public",
            OriginalLanguage = request.OriginalLanguage ?? author.PreferredSourceLanguage,
            TagsJson = request.TagsJson,
            HashtagsJson = request.HashtagsJson,
            CaptionsJson = request.CaptionsJson,
            ProcessingStatus = "Ready",
            ViewsCount = 0,
            LikesCount = 0,
            CommentsCount = 0,
            SharesCount = 0,
            CreatedAt = DateTime.UtcNow
        };

        dbContext.VideoItems.Add(video);
        author.VideosCount++;
        if (channel != null)
        {
            if (video.VideoType.Equals("Quick", StringComparison.OrdinalIgnoreCase)) channel.ShortsCount++;
            else channel.VideosCount++;
        }

        await dbContext.SaveChangesAsync(ct);

        return CreatedAtAction(nameof(GetVideoById), new { id = video.Id }, video);
    }

    [HttpPost("{id:guid}/like")]
    [AllowAnonymous]
    public async Task<IActionResult> LikeVideo(Guid id, [FromQuery] bool? unlike = null, CancellationToken ct = default)
    {
        var video = await dbContext.VideoItems.FindAsync(new object[] { id }, ct);
        if (video == null) return NotFound();

        var userId = GetUserId();
        bool isLikedNow = false;

        if (userId != Guid.Empty)
        {
            var existingLike = await dbContext.SavedContents
                .FirstOrDefaultAsync(s => s.UserId == userId && s.ContentId == id && s.ContentType == "VideoLike", ct);

            if (unlike == true || (unlike == null && existingLike != null))
            {
                if (existingLike != null)
                {
                    dbContext.SavedContents.Remove(existingLike);
                    video.LikesCount = Math.Max(0, video.LikesCount - 1);
                }
                isLikedNow = false;
            }
            else
            {
                if (existingLike == null)
                {
                    dbContext.SavedContents.Add(new SavedContent
                    {
                        UserId = userId,
                        ContentId = id,
                        ContentType = "VideoLike",
                        CreatedAt = DateTime.UtcNow
                    });
                    video.LikesCount++;
                }
                isLikedNow = true;
            }
        }
        else
        {
            if (unlike == true)
            {
                video.LikesCount = Math.Max(0, video.LikesCount - 1);
                isLikedNow = false;
            }
            else
            {
                video.LikesCount++;
                isLikedNow = true;
            }
        }

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { video.Id, video.LikesCount, isLiked = isLikedNow });
    }

    [HttpPost("progress")]
    [Authorize]
    public async Task<IActionResult> UpdateWatchProgress([FromBody] WatchProgressRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var video = await dbContext.VideoItems.FirstOrDefaultAsync(v => v.Id == request.VideoId, ct);
        if (video == null) return NotFound("Video not found.");

        video.ViewsCount++;

        var history = await dbContext.WatchHistories.FirstOrDefaultAsync(h => h.UserId == userId && h.VideoId == request.VideoId, ct);
        if (history == null)
        {
            history = new WatchHistory
            {
                UserId = userId,
                VideoId = request.VideoId,
                StartPositionSeconds = request.StartPositionSeconds,
                WatchDurationSeconds = request.WatchDurationSeconds,
                Completed = request.Completed,
                LastWatchedAt = DateTime.UtcNow
            };
            dbContext.WatchHistories.Add(history);
        }
        else
        {
            history.StartPositionSeconds = request.StartPositionSeconds;
            history.WatchDurationSeconds += request.WatchDurationSeconds;
            history.Completed = request.Completed;
            history.LastWatchedAt = DateTime.UtcNow;
        }

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { message = "Watch progress recorded successfully." });
    }

    [HttpGet("history")]
    [Authorize]
    public async Task<IActionResult> GetWatchHistory(CancellationToken ct = default)
    {
        var userId = GetUserId();
        var history = await dbContext.WatchHistories
            .AsNoTracking()
            .Where(h => h.UserId == userId)
            .Include(h => h.Video)
            .ThenInclude(v => v!.Author)
            .OrderByDescending(h => h.LastWatchedAt)
            .Select(h => new WatchHistoryItemDto(
                h.Id,
                h.VideoId,
                h.Video != null ? h.Video.Title : "Video",
                h.Video != null ? h.Video.ThumbnailUrl : "https://i.pravatar.cc/150",
                h.Video != null ? h.Video.Duration : "00:00",
                h.Video != null && h.Video.Author != null ? h.Video.Author.DisplayName : "Creator",
                h.StartPositionSeconds,
                h.WatchDurationSeconds,
                h.Completed,
                h.LastWatchedAt
            ))
            .ToListAsync(ct);

        return Ok(history);
    }

    [HttpDelete("history")]
    [Authorize]
    public async Task<IActionResult> ClearWatchHistory(CancellationToken ct = default)
    {
        var userId = GetUserId();
        var items = await dbContext.WatchHistories.Where(h => h.UserId == userId).ToListAsync(ct);
        foreach (var item in items) dbContext.WatchHistories.Remove(item);
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { message = "Watch history cleared successfully." });
    }

    [HttpPut("{id:guid}")]
    [Authorize]
    public async Task<IActionResult> EditVideo(Guid id, [FromBody] CreateVideoUploadRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var video = await dbContext.VideoItems.FirstOrDefaultAsync(v => v.Id == id && v.AuthorId == userId, ct);
        if (video == null) return NotFound("Video not found or unauthorized.");

        if (!string.IsNullOrWhiteSpace(request.Title)) video.Title = request.Title.Trim();
        if (request.Description != null) video.Description = request.Description.Trim();
        if (request.Category != null) video.Category = request.Category;
        if (request.ThumbnailUrl != null) video.ThumbnailUrl = request.ThumbnailUrl;
        if (request.Privacy != null) video.Privacy = request.Privacy;

        await dbContext.SaveChangesAsync(ct);
        return Ok(video);
    }

    [HttpGet("{id:guid}/comments")]
    public async Task<IActionResult> GetVideoComments(Guid id, CancellationToken ct = default)
    {
        var comments = await dbContext.VideoComments
            .AsNoTracking()
            .Where(c => c.VideoId == id && c.ParentCommentId == null)
            .Include(c => c.User)
            .Include(c => c.Replies)
            .ThenInclude(r => r.User)
            .OrderByDescending(c => c.CreatedAt)
            .Select(c => new
            {
                c.Id,
                c.VideoId,
                c.ParentCommentId,
                c.UserId,
                UserName = c.User != null ? c.User.DisplayName : "Viewer",
                UserAvatar = c.User != null ? (c.User.AvatarUrl ?? "https://i.pravatar.cc/150") : "https://i.pravatar.cc/150",
                c.CommentText,
                c.CreatedAt,
                RepliesCount = c.Replies.Count,
                Replies = c.Replies
                    .OrderBy(r => r.CreatedAt)
                    .Select(r => new
                    {
                        r.Id,
                        r.VideoId,
                        r.ParentCommentId,
                        r.UserId,
                        UserName = r.User != null ? r.User.DisplayName : "Viewer",
                        UserAvatar = r.User != null ? (r.User.AvatarUrl ?? "https://i.pravatar.cc/150") : "https://i.pravatar.cc/150",
                        r.CommentText,
                        r.CreatedAt
                    })
                    .ToList()
            })
            .ToListAsync(ct);

        return Ok(comments);
    }

    [HttpPost("{id:guid}/comments")]
    public async Task<IActionResult> AddVideoComment(Guid id, [FromBody] AddVideoCommentRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.CommentText))
            return BadRequest("Comment text is required.");

        var video = await dbContext.VideoItems.FirstOrDefaultAsync(v => v.Id == id, ct);
        if (video == null) return NotFound("Video not found.");

        var currentUserId = GetUserId();
        Guid userId = currentUserId != Guid.Empty ? currentUserId : (request.UserId ?? Guid.Empty);

        var userExists = userId != Guid.Empty && await dbContext.Users.AnyAsync(u => u.Id == userId, ct);
        if (!userExists)
        {
            var firstUser = await dbContext.Users.FirstOrDefaultAsync(ct);
            if (firstUser != null)
            {
                userId = firstUser.Id;
            }
            else
            {
                var guestUser = new AppUser
                {
                    Id = Guid.NewGuid(),
                    DisplayName = "Guest Viewer",
                    Email = "guest@voicetranslator.app",
                    PasswordHash = "GUEST_DEFAULT_HASH",
                    PreferredSourceLanguage = "bn",
                    PreferredTargetLanguage = "en",
                    CreatedAt = DateTimeOffset.UtcNow
                };
                dbContext.Users.Add(guestUser);
                await dbContext.SaveChangesAsync(ct);
                userId = guestUser.Id;
            }
        }

        var comment = new VideoComment
        {
            Id = Guid.NewGuid(),
            VideoId = id,
            UserId = userId,
            CommentText = request.CommentText.Trim(),
            CreatedAt = DateTime.UtcNow
        };

        dbContext.VideoComments.Add(comment);
        video.CommentsCount++;
        await dbContext.SaveChangesAsync(ct);

        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);

        return Ok(new
        {
            comment.Id,
            comment.VideoId,
            comment.UserId,
            UserName = user?.DisplayName ?? "Viewer",
            UserAvatar = user?.AvatarUrl ?? "https://i.pravatar.cc/150",
            comment.CommentText,
            comment.CreatedAt
        });
    }

    [HttpPost("{id:guid}/comments/{commentId:guid}/replies")]
    [Authorize]
    public async Task<IActionResult> AddVideoCommentReply(
        Guid id,
        Guid commentId,
        [FromBody] AddVideoReplyRequest request,
        CancellationToken ct = default)
    {
        var userId = GetUserId();
        if (userId == Guid.Empty) return Unauthorized();

        var text = !string.IsNullOrWhiteSpace(request.CommentText) ? request.CommentText : request.Content;
        if (string.IsNullOrWhiteSpace(text))
            return BadRequest("Reply text is required.");

        var video = await dbContext.VideoItems.FirstOrDefaultAsync(v => v.Id == id, ct);
        if (video == null) return NotFound("Video not found.");

        var parentComment = await dbContext.VideoComments.FirstOrDefaultAsync(c => c.Id == commentId && c.VideoId == id, ct);
        if (parentComment == null) return NotFound("Parent comment not found.");

        var reply = new VideoComment
        {
            Id = Guid.NewGuid(),
            VideoId = id,
            UserId = userId,
            ParentCommentId = commentId,
            CommentText = text.Trim(),
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.VideoComments.Add(reply);
        video.CommentsCount++;
        await dbContext.SaveChangesAsync(ct);

        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);

        return Ok(new
        {
            reply.Id,
            reply.VideoId,
            reply.ParentCommentId,
            reply.UserId,
            UserName = user?.DisplayName ?? "Viewer",
            UserAvatar = user?.AvatarUrl ?? "https://i.pravatar.cc/150",
            reply.CommentText,
            reply.CreatedAt
        });
    }

    [HttpDelete("{id:guid}")]
    [Authorize]
    public async Task<IActionResult> DeleteVideo(Guid id, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var video = await dbContext.VideoItems.FirstOrDefaultAsync(v => v.Id == id && v.AuthorId == userId, ct);
        if (video == null) return NotFound("Video not found or unauthorized.");

        var author = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (author != null && author.VideosCount > 0)
        {
            author.VideosCount--;
        }

        if (video.ChannelId.HasValue)
        {
            var channel = await dbContext.Channels.FirstOrDefaultAsync(c => c.Id == video.ChannelId.Value, ct);
            if (channel != null)
            {
                if (video.VideoType.Equals("Quick", StringComparison.OrdinalIgnoreCase) && channel.ShortsCount > 0)
                {
                    channel.ShortsCount--;
                }
                else if (channel.VideosCount > 0)
                {
                    channel.VideosCount--;
                }
            }
        }

        dbContext.VideoItems.Remove(video);
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { message = "Video deleted successfully." });
    }

    [HttpPost("transcode-pipeline")]
    public async Task<IActionResult> TriggerTranscodePipeline([FromBody] VideoTranscodePipelineRequest request, CancellationToken ct = default)
    {
        var video = await dbContext.VideoItems.FirstOrDefaultAsync(v => v.Id == request.VideoId, ct);
        if (video == null) return NotFound("Video not found.");

        video.ProcessingStatus = "Ready";

        var resolutions = new List<VideoResolutionDto>
        {
            new("1080p", ResolveQualityUrl(video.VideoUrl, "_1080p"), 4500, "1920x1080"),
            new("720p", ResolveQualityUrl(video.VideoUrl, "_720p"), 2500, "1280x720"),
            new("480p", ResolveQualityUrl(video.VideoUrl, "_480p"), 1200, "854x480"),
            new("360p", ResolveQualityUrl(video.VideoUrl, "_360p"), 600, "640x360")
        };

        video.QualityLevelsJson = JsonSerializer.Serialize(resolutions);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new
        {
            videoId = video.Id,
            status = video.ProcessingStatus,
            resolutions
        });
    }

    private static string ResolveQualityUrl(string? baseUrl, string suffix)
    {
        if (string.IsNullOrWhiteSpace(baseUrl)) return string.Empty;

        if (!baseUrl.StartsWith("http://", StringComparison.OrdinalIgnoreCase)
            && !baseUrl.StartsWith("https://", StringComparison.OrdinalIgnoreCase)
            && baseUrl.EndsWith(".mp4", StringComparison.OrdinalIgnoreCase))
        {
            var candidateUrl = baseUrl[..^4] + suffix + ".mp4";
            var relativePath = candidateUrl.TrimStart('/').Replace('/', Path.DirectorySeparatorChar);
            var physicalPath = Path.Combine(Directory.GetCurrentDirectory(), "wwwroot", relativePath);
            if (System.IO.File.Exists(physicalPath))
            {
                return candidateUrl;
            }
        }

        return baseUrl;
    }

    [HttpGet("{id:guid}/resolutions")]
    public async Task<IActionResult> GetVideoResolutions(Guid id, CancellationToken ct = default)
    {
        var video = await dbContext.VideoItems.AsNoTracking().FirstOrDefaultAsync(v => v.Id == id, ct);
        if (video == null) return NotFound("Video not found.");

        if (!string.IsNullOrWhiteSpace(video.QualityLevelsJson))
        {
            try
            {
                var levels = JsonSerializer.Deserialize<List<VideoResolutionDto>>(video.QualityLevelsJson, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });
                if (levels != null && levels.Count > 0)
                {
                    return Ok(levels);
                }
            }
            catch
            {
                // Fallback to dynamic resolution generation
            }
        }

        var fallbackResolutions = new List<VideoResolutionDto>
        {
            new("1080p", video.VideoUrl, 4500, "1920x1080"),
            new("720p", video.VideoUrl, 2500, "1280x720"),
            new("480p", video.VideoUrl, 1200, "854x480"),
            new("360p", video.VideoUrl, 600, "640x360")
        };

        return Ok(fallbackResolutions);
    }

    [HttpGet("camera-filters")]
    public IActionResult GetCameraFilters()
    {
        var filters = new List<CameraFilterPresetDto>
        {
            new("original", "Original", "Basic", "identity", "Natural standard viewfinder without modifications"),
            new("vintage", "Vintage Film", "Retro", "sepia_warmth", "Warm retro film grain and sepia tone"),
            new("cyberpunk", "Cyberpunk", "Vibrant", "neon_cyan_magenta", "High contrast neon blues and vibrant magenta"),
            new("noir", "Noir Classic", "Monochrome", "high_contrast_bw", "Dramatic cinema black and white lighting"),
            new("golden_hour", "Golden Hour", "Atmospheric", "amber_sunset", "Warm golden sunlight luminescence"),
            new("vivid", "Vivid Galaxy", "Vibrant", "saturated_boost", "Rich color saturation and clarity boost"),
            new("pastel", "Pastel Dream", "Artistic", "soft_matte", "Gentle pastel tones and lowered highlights"),
            new("emerald", "Emerald Coast", "Nature", "lush_teal_green", "Rich tropical greens and teal skies"),
            new("beauty", "Beauty Glow", "Portrait", "skin_soften", "Subtle skin smoothing and soft luminance glow")
        };

        return Ok(filters);
    }

    [HttpPost("{id:guid}/report")]
    [Authorize]
    public async Task<IActionResult> ReportVideo(Guid id, [FromBody] ReportVideoRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var videoExists = await dbContext.VideoItems.AnyAsync(v => v.Id == id, ct);
        if (!videoExists) return NotFound("Video not found.");

        var report = new Report
        {
            ReporterUserId = userId,
            TargetType = "Video",
            TargetId = id,
            Reason = string.IsNullOrWhiteSpace(request.Reason) ? "Other" : request.Reason.Trim(),
            Details = request.Details?.Trim(),
            Status = "Pending",
            CreatedAt = DateTime.UtcNow
        };

        dbContext.Reports.Add(report);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { message = "Report submitted successfully.", reportId = report.Id });
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

public record CreateVideoUploadRequest(
    Guid? ChannelId,
    string Title,
    string? Description,
    string? VideoType,
    string? Category,
    string? VideoUrl,
    string? ThumbnailUrl,
    string? Duration,
    string? Privacy,
    string? OriginalLanguage,
    string? TagsJson,
    string? HashtagsJson,
    string? CaptionsJson
);

public record AddVideoCommentRequest(string CommentText, Guid? UserId);

public record AddVideoReplyRequest(string? CommentText, string? Content = null);
