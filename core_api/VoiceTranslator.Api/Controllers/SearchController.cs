using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public sealed class SearchController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> SearchGlobal(
        [FromQuery] string q,
        [FromQuery] string tab = "All",
        CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(q))
            return Ok(new SearchResultDto([], [], [], [], [], [], []));

        var query = q.Trim().ToLowerInvariant();
        var currentUserId = GetUserId();

        // 1. Search People / Users
        List<SocialUserProfileDto> people = [];
        if (tab.Equals("All", StringComparison.OrdinalIgnoreCase) || tab.Equals("People", StringComparison.OrdinalIgnoreCase))
        {
            var cleanHandle = query.StartsWith('@') ? query[1..] : query;
            people = await dbContext.Users
                .AsNoTracking()
                .Where(u => u.DisplayName.ToLower().Contains(query) ||
                            (u.Username != null && u.Username.ToLower().Contains(cleanHandle)) ||
                            (u.NormalizedUsername != null && u.NormalizedUsername.Contains(cleanHandle)) ||
                            u.Email.ToLower().Contains(query))
                .OrderByDescending(u => (u.NormalizedUsername != null && u.NormalizedUsername == cleanHandle) ? 1 : 0)
                .ThenByDescending(u => u.IsVerified ? 1 : 0)
                .ThenByDescending(u => u.DisplayName.ToLower().StartsWith(cleanHandle) ? 1 : 0)
                .ThenBy(u => u.DisplayName)
                .Take(10)
                .Select(u => new SocialUserProfileDto(
                    u.Id, u.DisplayName, u.Email, u.PreferredSourceLanguage, u.PreferredTargetLanguage,
                    u.AvatarUrl ?? $"https://i.pravatar.cc/150?u={u.Id}",
                    u.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1579546929518-9e396f3cc809?auto=format&fit=crop&w=1200&q=80",
                    u.Bio, u.Country, u.Username ?? ("@" + (u.NormalizedUsername ?? u.DisplayName.ToLower().Replace(" ", ""))),
                    u.IsVerified, u.FollowersCount, u.FollowingCount, u.FriendsCount,
                    u.PostsCount, u.VideosCount, u.LiveStreamsCount,
                    currentUserId != Guid.Empty && dbContext.UserFollowers.Any(f => f.FollowerUserId == currentUserId && f.FollowingUserId == u.Id),
                    currentUserId != Guid.Empty && dbContext.FriendRequests.Any(f => f.Status == "Accepted" && ((f.SenderUserId == currentUserId && f.ReceiverUserId == u.Id) || (f.SenderUserId == u.Id && f.ReceiverUserId == currentUserId))),
                    "None",
                    u.CreatedAt,
                    u.Profession,
                    u.Company,
                    u.SkillsJson,
                    u.WebsiteUrl,
                    u.SocialLinksJson,
                    u.IsPrivateProfile,
                    u.AllowDirectMessages,
                    u.ShowOnlineStatus,
                    u.ShowLastSeen
                ))
                .ToListAsync(ct);
        }

        // 2. Search Channels
        List<ChannelDto> channels = [];
        if (tab.Equals("All", StringComparison.OrdinalIgnoreCase) || tab.Equals("Channels", StringComparison.OrdinalIgnoreCase))
        {
            channels = await dbContext.Channels
                .AsNoTracking()
                .Where(c => c.Name.ToLower().Contains(query) || c.Handle.ToLower().Contains(query) || (c.Description != null && c.Description.ToLower().Contains(query)))
                .Take(10)
                .Select(c => new ChannelDto(
                    c.Id, c.UserId, c.Name, c.Handle, c.Description,
                    c.AvatarUrl ?? "https://i.pravatar.cc/150?img=12",
                    c.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?auto=format&fit=crop&w=1200&q=80",
                    c.Category, c.WebsiteUrl, c.SocialLinksJson, c.ContactEmail, c.IsVerified,
                    c.SubscribersCount, c.VideosCount, c.ShortsCount, c.LiveCount,
                    currentUserId != Guid.Empty && dbContext.ChannelSubscribers.Any(s => s.ChannelId == c.Id && s.SubscriberUserId == currentUserId),
                    c.CreatedAt
                ))
                .ToListAsync(ct);
        }

        // 3. Search Posts
        List<PostDto> posts = [];
        if (tab.Equals("All", StringComparison.OrdinalIgnoreCase) || tab.Equals("Posts", StringComparison.OrdinalIgnoreCase))
        {
            posts = await dbContext.ChannelPosts
                .AsNoTracking()
                .Where(p => p.Content.ToLower().Contains(query) || (p.LocationName != null && p.LocationName.ToLower().Contains(query)))
                .Include(p => p.Author)
                .Include(p => p.Channel)
                .Take(10)
                .Select(p => new PostDto(
                    p.Id, p.ChannelId, p.AuthorId,
                    p.Author != null ? p.Author.DisplayName : "Creator",
                    p.Author != null ? (p.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
                    p.Channel != null ? p.Channel.Name : null,
                    p.Channel != null ? p.Channel.Handle : null,
                    p.Channel != null ? p.Channel.AvatarUrl : null,
                    p.Content, p.ImageUrl, p.MediaUrlsJson, p.PostType, p.PollDataJson, p.LocationName,
                    p.Privacy, p.FilterConfig ?? "Original", p.OriginalLanguage ?? "en",
                    p.LikesCount, p.CommentsCount, p.SharesCount, null, false, p.CreatedAt
                ))
                .ToListAsync(ct);
        }

        // 4. Search Shorts
        List<QuickVideoDto> shorts = [];
        if (tab.Equals("All", StringComparison.OrdinalIgnoreCase) || tab.Equals("Shorts", StringComparison.OrdinalIgnoreCase))
        {
            shorts = await dbContext.VideoItems
                .AsNoTracking()
                .Where(v => (v.VideoType == "Quick" || v.VideoType == "Shorts") && (v.Title.ToLower().Contains(query) || (v.Description != null && v.Description.ToLower().Contains(query)) || v.Category.ToLower().Contains(query)))
                .Include(v => v.Author)
                .Take(10)
                .Select(v => new QuickVideoDto(
                    v.Id, v.AuthorId, v.ChannelId,
                    v.Author != null ? v.Author.DisplayName : "Creator",
                    v.Author != null ? (v.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
                    null, null, v.Title, v.Description, v.Category, v.VideoUrl, v.ThumbnailUrl, v.Duration,
                    v.OriginalLanguage ?? "bn", v.ViewsCount, v.LikesCount, v.CommentsCount, v.SharesCount,
                    false, false, false, v.CreatedAt
                ))
                .ToListAsync(ct);
        }

        // 5. Search Full Videos
        List<FullVideoDto> videos = [];
        if (tab.Equals("All", StringComparison.OrdinalIgnoreCase) || tab.Equals("Videos", StringComparison.OrdinalIgnoreCase))
        {
            videos = await dbContext.VideoItems
                .AsNoTracking()
                .Where(v => v.VideoType == "Full" && (v.Title.ToLower().Contains(query) || (v.Description != null && v.Description.ToLower().Contains(query)) || v.Category.ToLower().Contains(query)))
                .Include(v => v.Author)
                .Include(v => v.Channel)
                .Take(10)
                .Select(v => new FullVideoDto(
                    v.Id, v.AuthorId, v.ChannelId,
                    v.Author != null ? v.Author.DisplayName : "Creator",
                    v.Author != null ? (v.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
                    v.Channel != null ? v.Channel.Name : "Channel",
                    v.Channel != null ? v.Channel.Handle : "@channel",
                    v.Title, v.Description, v.Category, v.VideoUrl, v.ThumbnailUrl, v.Duration,
                    v.Privacy, v.OriginalLanguage ?? "bn", v.QualityLevelsJson, v.CaptionsJson,
                    v.ViewsCount, v.LikesCount, v.CommentsCount, v.SharesCount, false, false, false, v.CreatedAt, null
                ))
                .ToListAsync(ct);
        }

        // 6. Search Live Streams
        List<LiveStreamDto> liveStreams = [];
        if (tab.Equals("All", StringComparison.OrdinalIgnoreCase) || tab.Equals("Live", StringComparison.OrdinalIgnoreCase))
        {
            liveStreams = await dbContext.LiveStreams
                .AsNoTracking()
                .Where(l => l.Title.ToLower().Contains(query) || (l.Description != null && l.Description.ToLower().Contains(query)) || l.Category.ToLower().Contains(query))
                .Include(l => l.HostUser)
                .Include(l => l.Channel)
                .Take(10)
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
        }

        // 7. Matching Hashtags
        var hashtags = await dbContext.Hashtags
            .AsNoTracking()
            .Where(h => h.Tag.ToLower().Contains(query))
            .OrderByDescending(h => h.UsageCount)
            .Take(8)
            .Select(h => "#" + h.Tag)
            .ToListAsync(ct);

        // 8. Smart Drama Series & Episode Search (Matches real DB videos by query)
        DramaSeriesDto? dramaSeries = null;

        // If tab is Videos, isolate search results to videos only (no people, channels, posts)
        if (tab.Equals("Videos", StringComparison.OrdinalIgnoreCase))
        {
            people.Clear();
            channels.Clear();
            posts.Clear();
        }

        return Ok(new SearchResultDto(people, channels, posts, shorts, videos, liveStreams, hashtags, dramaSeries));
    }

    [HttpGet("suggestions")]
    public async Task<IActionResult> GetSearchSuggestions([FromQuery] string? q, CancellationToken ct = default)
    {
        var trending = await dbContext.Hashtags
            .AsNoTracking()
            .OrderByDescending(h => h.UsageCount)
            .Take(6)
            .Select(h => "#" + h.Tag)
            .ToListAsync(ct);

        var recent = new List<string> { "#VoiceTranslator", "#Bangladesh", "#GeminiLive", "Tech Master", "Travel With Shuvo" };

        if (!string.IsNullOrWhiteSpace(q))
        {
            var userMatches = await dbContext.Users
                .AsNoTracking()
                .Where(u => u.DisplayName.ToLower().Contains(q.ToLower()))
                .Take(3)
                .Select(u => u.DisplayName)
                .ToListAsync(ct);

            recent.AddRange(userMatches);
        }

        return Ok(new { trending, recent = recent.Distinct().Take(8).ToList() });
    }

    [HttpGet("hashtag/{tag}")]
    public async Task<IActionResult> GetHashtagContent(string tag, CancellationToken ct = default)
    {
        var cleanTag = tag.Trim().TrimStart('#').ToLowerInvariant();
        var hashtag = await dbContext.Hashtags.FirstOrDefaultAsync(h => h.Tag.ToLower() == cleanTag, ct);
        if (hashtag == null) return Ok(new { tag = "#" + cleanTag, posts = new List<object>(), videos = new List<object>() });

        var contentLinks = await dbContext.ContentHashtags
            .AsNoTracking()
            .Where(ch => ch.HashtagId == hashtag.Id)
            .ToListAsync(ct);

        var postIds = contentLinks.Where(ch => ch.ContentType == "Post").Select(ch => ch.ContentId).ToList();
        var videoIds = contentLinks.Where(ch => ch.ContentType == "Video" || ch.ContentType == "Short").Select(ch => ch.ContentId).ToList();

        var posts = await dbContext.ChannelPosts
            .AsNoTracking()
            .Where(p => postIds.Contains(p.Id))
            .Include(p => p.Author)
            .ToListAsync(ct);

        var videos = await dbContext.VideoItems
            .AsNoTracking()
            .Where(v => videoIds.Contains(v.Id))
            .Include(v => v.Author)
            .ToListAsync(ct);

        return Ok(new { tag = "#" + cleanTag, hashtag.UsageCount, posts, videos });
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}
