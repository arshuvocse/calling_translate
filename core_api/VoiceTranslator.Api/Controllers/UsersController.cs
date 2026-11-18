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
[Authorize]
[Route("api/[controller]")]
public sealed class UsersController(IApplicationDbContext dbContext, IUsernameValidator usernameValidator) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetUsers(CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();
        var users = await dbContext.Users
            .OrderBy(x => x.DisplayName)
            .Select(x => new SocialUserProfileDto(
                x.Id,
                x.DisplayName,
                x.Email,
                x.PreferredSourceLanguage,
                x.PreferredTargetLanguage,
                x.AvatarUrl ?? $"https://i.pravatar.cc/150?u={x.Id}",
                x.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1579546929518-9e396f3cc809?auto=format&fit=crop&w=1200&q=80",
                x.Bio ?? "Living across languages with Voice Translator 🌌",
                x.Country ?? "Global",
                x.Username ?? ("@" + x.DisplayName.ToLower().Replace(" ", "")),
                x.IsVerified,
                x.FollowersCount,
                x.FollowingCount,
                x.FriendsCount,
                x.PostsCount,
                x.VideosCount,
                x.LiveStreamsCount,
                dbContext.UserFollowers.Any(f => f.FollowerUserId == currentUserId && f.FollowingUserId == x.Id),
                dbContext.FriendRequests.Any(f => f.Status == "Accepted" && ((f.SenderUserId == currentUserId && f.ReceiverUserId == x.Id) || (f.SenderUserId == x.Id && f.ReceiverUserId == currentUserId))),
                dbContext.FriendRequests.Where(f => (f.SenderUserId == currentUserId && f.ReceiverUserId == x.Id) || (f.SenderUserId == x.Id && f.ReceiverUserId == currentUserId)).Select(f => f.Status).FirstOrDefault() ?? "None",
                x.CreatedAt,
                x.Profession,
                x.Company,
                x.SkillsJson,
                x.WebsiteUrl,
                x.SocialLinksJson,
                x.IsPrivateProfile,
                x.AllowDirectMessages,
                x.ShowOnlineStatus,
                x.ShowLastSeen
            ))
            .ToListAsync(cancellationToken);

        return Ok(users);
    }

    [HttpGet("nearby")]
    [AllowAnonymous]
    public async Task<IActionResult> GetNearbyUsers(
        [FromQuery] double? lat = 22.3836,
        [FromQuery] double? lng = 91.7883,
        CancellationToken cancellationToken = default)
    {
        var users = await dbContext.Users
            .OrderBy(x => x.DisplayName)
            .Take(25)
            .Select(x => new
            {
                Id = x.Id,
                Name = x.DisplayName,
                Username = x.Username ?? ("@" + x.DisplayName.ToLower().Replace(" ", "")),
                AvatarUrl = x.AvatarUrl ?? $"https://i.pravatar.cc/150?u={x.Id}",
                Bio = x.Bio,
                Country = x.Country ?? "Bangladesh",
                IsVerified = x.IsVerified,
                IsOnline = true
            })
            .ToListAsync(cancellationToken);

        return Ok(users);
    }

    [HttpGet("me")]
    public async Task<IActionResult> GetMyProfile(CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Id == userId, cancellationToken);
        if (user is null) return NotFound("User not found.");

        var followersCount = await dbContext.UserFollowers.CountAsync(f => f.FollowingUserId == userId, cancellationToken);
        var followingCount = await dbContext.UserFollowers.CountAsync(f => f.FollowerUserId == userId, cancellationToken);
        var friendsCount = await dbContext.FriendRequests.CountAsync(f => f.Status == "Accepted" && (f.SenderUserId == userId || f.ReceiverUserId == userId), cancellationToken);
        var postsCount = await dbContext.ChannelPosts.CountAsync(p => p.AuthorId == userId, cancellationToken);
        var videosCount = await dbContext.VideoItems.CountAsync(v => v.AuthorId == userId, cancellationToken);
        var liveStreamsCount = await dbContext.LiveStreams.CountAsync(l => l.HostUserId == userId, cancellationToken);

        var dto = new SocialUserProfileDto(
            user.Id,
            user.DisplayName,
            user.Email,
            user.PreferredSourceLanguage,
            user.PreferredTargetLanguage,
            user.AvatarUrl ?? $"https://i.pravatar.cc/150?u={user.Id}",
            user.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1579546929518-9e396f3cc809?auto=format&fit=crop&w=1200&q=80",
            user.Bio ?? "Living across languages with Voice Translator 🌌",
            user.Country ?? "Bangladesh",
            user.Username ?? ("@" + user.DisplayName.ToLower().Replace(" ", "")),
            user.IsVerified,
            followersCount,
            followingCount,
            friendsCount,
            postsCount,
            videosCount,
            liveStreamsCount,
            false,
            false,
            "Self",
            user.CreatedAt,
            user.Profession,
            user.Company,
            user.SkillsJson,
            user.WebsiteUrl,
            user.SocialLinksJson,
            user.IsPrivateProfile,
            user.AllowDirectMessages,
            user.ShowOnlineStatus,
            user.ShowLastSeen
        );

        return Ok(dto);
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetUserProfile(Guid id, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Id == id, cancellationToken);
        if (user is null) return NotFound("User not found.");

        var followersCount = await dbContext.UserFollowers.CountAsync(f => f.FollowingUserId == id, cancellationToken);
        var followingCount = await dbContext.UserFollowers.CountAsync(f => f.FollowerUserId == id, cancellationToken);
        var friendsCount = await dbContext.FriendRequests.CountAsync(f => f.Status == "Accepted" && (f.SenderUserId == id || f.ReceiverUserId == id), cancellationToken);
        var postsCount = await dbContext.ChannelPosts.CountAsync(p => p.AuthorId == id, cancellationToken);
        var videosCount = await dbContext.VideoItems.CountAsync(v => v.AuthorId == id, cancellationToken);
        var liveStreamsCount = await dbContext.LiveStreams.CountAsync(l => l.HostUserId == id, cancellationToken);

        var isFollowing = await dbContext.UserFollowers.AnyAsync(f => f.FollowerUserId == currentUserId && f.FollowingUserId == id, cancellationToken);
        var isFriend = await dbContext.FriendRequests.AnyAsync(f => f.Status == "Accepted" && ((f.SenderUserId == currentUserId && f.ReceiverUserId == id) || (f.SenderUserId == id && f.ReceiverUserId == currentUserId)), cancellationToken);
        var reqStatus = await dbContext.FriendRequests
            .Where(f => (f.SenderUserId == currentUserId && f.ReceiverUserId == id) || (f.SenderUserId == id && f.ReceiverUserId == currentUserId))
            .Select(f => f.Status)
            .FirstOrDefaultAsync(cancellationToken) ?? "None";

        var dto = new SocialUserProfileDto(
            user.Id,
            user.DisplayName,
            user.Email,
            user.PreferredSourceLanguage,
            user.PreferredTargetLanguage,
            user.AvatarUrl ?? $"https://i.pravatar.cc/150?u={user.Id}",
            user.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1579546929518-9e396f3cc809?auto=format&fit=crop&w=1200&q=80",
            user.Bio ?? "Living across languages with Voice Translator 🌌",
            user.Country ?? "Global",
            user.Username ?? ("@" + user.DisplayName.ToLower().Replace(" ", "")),
            user.IsVerified,
            followersCount,
            followingCount,
            friendsCount,
            postsCount,
            videosCount,
            liveStreamsCount,
            isFollowing,
            isFriend,
            reqStatus,
            user.CreatedAt,
            user.Profession,
            user.Company,
            user.SkillsJson,
            user.WebsiteUrl,
            user.SocialLinksJson,
            user.IsPrivateProfile,
            user.AllowDirectMessages,
            user.ShowOnlineStatus,
            user.ShowLastSeen
        );

        return Ok(dto);
    }

    [HttpPost("check-username")]
    [AllowAnonymous]
    public async Task<ActionResult<CheckUsernameResponse>> CheckUsername([FromBody] CheckUsernameRequest request, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(request.Username))
            return Ok(new CheckUsernameResponse(false, string.Empty, "Username cannot be empty."));

        var (isValid, errorReason) = usernameValidator.Validate(request.Username);
        var normalized = usernameValidator.Normalize(request.Username);

        if (!isValid)
            return Ok(new CheckUsernameResponse(false, normalized, errorReason));

        var isTaken = await dbContext.Users.AnyAsync(u => u.NormalizedUsername == normalized, cancellationToken);
        if (isTaken)
            return Ok(new CheckUsernameResponse(false, normalized, "Username is already taken by another user."));

        return Ok(new CheckUsernameResponse(true, normalized, null));
    }

    [HttpGet("username/{username}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetUserByUsername(string username, CancellationToken cancellationToken)
    {
        var normalized = usernameValidator.Normalize(username);
        var currentUserId = GetUserId();

        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.NormalizedUsername == normalized, cancellationToken);
        if (user is null) return NotFound($"User with username '@{normalized}' not found.");

        var followersCount = await dbContext.UserFollowers.CountAsync(f => f.FollowingUserId == user.Id, cancellationToken);
        var followingCount = await dbContext.UserFollowers.CountAsync(f => f.FollowerUserId == user.Id, cancellationToken);
        var friendsCount = await dbContext.FriendRequests.CountAsync(f => f.Status == "Accepted" && (f.SenderUserId == user.Id || f.ReceiverUserId == user.Id), cancellationToken);
        var postsCount = await dbContext.ChannelPosts.CountAsync(p => p.AuthorId == user.Id, cancellationToken);
        var videosCount = await dbContext.VideoItems.CountAsync(v => v.AuthorId == user.Id, cancellationToken);
        var liveStreamsCount = await dbContext.LiveStreams.CountAsync(l => l.HostUserId == user.Id, cancellationToken);

        var isFollowing = currentUserId != Guid.Empty && await dbContext.UserFollowers.AnyAsync(f => f.FollowerUserId == currentUserId && f.FollowingUserId == user.Id, cancellationToken);
        var isFriend = currentUserId != Guid.Empty && await dbContext.FriendRequests.AnyAsync(f => f.Status == "Accepted" && ((f.SenderUserId == currentUserId && f.ReceiverUserId == user.Id) || (f.SenderUserId == user.Id && f.ReceiverUserId == currentUserId)), cancellationToken);

        var dto = new SocialUserProfileDto(
            user.Id,
            user.DisplayName,
            user.Email,
            user.PreferredSourceLanguage,
            user.PreferredTargetLanguage,
            user.AvatarUrl ?? $"https://i.pravatar.cc/150?u={user.Id}",
            user.CoverPhotoUrl ?? "https://images.unsplash.com/photo-1579546929518-9e396f3cc809?auto=format&fit=crop&w=1200&q=80",
            user.Bio ?? "Living across languages with Voice Translator 🌌",
            user.Country ?? "Global",
            user.Username ?? ("@" + normalized),
            user.IsVerified,
            followersCount,
            followingCount,
            friendsCount,
            postsCount,
            videosCount,
            liveStreamsCount,
            isFollowing,
            isFriend,
            "None",
            user.CreatedAt,
            user.Profession,
            user.Company,
            user.SkillsJson,
            user.WebsiteUrl,
            user.SocialLinksJson,
            user.IsPrivateProfile,
            user.AllowDirectMessages,
            user.ShowOnlineStatus,
            user.ShowLastSeen
        );

        return Ok(dto);
    }

    [HttpGet("username-history")]
    public async Task<IActionResult> GetUsernameHistory(CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var history = await dbContext.UsernameHistories
            .AsNoTracking()
            .Where(h => h.UserId == userId)
            .OrderByDescending(h => h.ChangedAt)
            .Select(h => new UsernameHistoryDto(h.Id, h.OldUsername, h.NewUsername, h.ChangedAt))
            .ToListAsync(cancellationToken);

        return Ok(history);
    }

    [HttpPut("profile")]
    [HttpPost("profile")]
    public async Task<IActionResult> UpdateProfile([FromBody] UpdateUserProfileRequest request, CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Id == userId, cancellationToken);
        if (user is null) return NotFound();

        // Check if username update is requested
        if (!string.IsNullOrWhiteSpace(request.Username))
        {
            var requestedNorm = usernameValidator.Normalize(request.Username);
            if (!string.Equals(user.NormalizedUsername, requestedNorm, StringComparison.OrdinalIgnoreCase))
            {
                var (isValid, errorReason) = usernameValidator.Validate(request.Username);
                if (!isValid)
                    return BadRequest(errorReason);

                // Enforce 14-day username change cooldown
                if (user.UsernameChangedAt.HasValue && (DateTimeOffset.UtcNow - user.UsernameChangedAt.Value).TotalDays < 14)
                {
                    var daysRemaining = Math.Ceiling(14 - (DateTimeOffset.UtcNow - user.UsernameChangedAt.Value).TotalDays);
                    return BadRequest($"Username can only be changed once every 14 days. Please try again in {daysRemaining} days.");
                }

                if (await dbContext.Users.AnyAsync(u => u.NormalizedUsername == requestedNorm && u.Id != userId, cancellationToken))
                    return Conflict("Username is already taken by another user.");

                var oldUsername = user.Username ?? ("@" + (user.NormalizedUsername ?? user.DisplayName.ToLower().Replace(" ", "")));
                var newUsername = "@" + requestedNorm;

                // Log audit history
                dbContext.UsernameHistories.Add(new UsernameHistory
                {
                    UserId = userId,
                    OldUsername = oldUsername,
                    NewUsername = newUsername,
                    ChangedAt = DateTimeOffset.UtcNow
                });

                user.Username = newUsername;
                user.NormalizedUsername = requestedNorm;
                user.UsernameChangedAt = DateTimeOffset.UtcNow;

                // Security notification
                dbContext.Notifications.Add(new NotificationItem
                {
                    UserId = userId,
                    Type = "System",
                    Category = "System",
                    Title = "Username Changed",
                    Body = $"Your globally unique @Username was successfully changed to {newUsername}.",
                    CreatedAt = DateTime.UtcNow
                });
            }
        }

        if (!string.IsNullOrWhiteSpace(request.DisplayName)) user.DisplayName = request.DisplayName.Trim();
        if (!string.IsNullOrWhiteSpace(request.Bio)) user.Bio = request.Bio.Trim();
        if (!string.IsNullOrWhiteSpace(request.Country)) user.Country = request.Country.Trim();
        if (!string.IsNullOrWhiteSpace(request.AvatarUrl)) user.AvatarUrl = request.AvatarUrl.Trim();
        if (!string.IsNullOrWhiteSpace(request.CoverPhotoUrl)) user.CoverPhotoUrl = request.CoverPhotoUrl.Trim();
        if (!string.IsNullOrWhiteSpace(request.PreferredSourceLanguage))
        {
            var trimmedSrc = request.PreferredSourceLanguage.Trim();
            user.PreferredSourceLanguage = trimmedSrc.Length > 12 ? trimmedSrc[..12] : trimmedSrc;
        }
        if (!string.IsNullOrWhiteSpace(request.PreferredTargetLanguage))
        {
            var trimmedTgt = request.PreferredTargetLanguage.Trim();
            user.PreferredTargetLanguage = trimmedTgt.Length > 12 ? trimmedTgt[..12] : trimmedTgt;
        }

        if (request.Profession != null) user.Profession = request.Profession.Trim();
        if (request.Company != null) user.Company = request.Company.Trim();
        if (request.SkillsJson != null) user.SkillsJson = request.SkillsJson.Trim();
        if (request.WebsiteUrl != null) user.WebsiteUrl = request.WebsiteUrl.Trim();
        if (request.SocialLinksJson != null) user.SocialLinksJson = request.SocialLinksJson.Trim();
        if (request.IsPrivateProfile.HasValue) user.IsPrivateProfile = request.IsPrivateProfile.Value;
        if (!string.IsNullOrWhiteSpace(request.AllowDirectMessages)) user.AllowDirectMessages = request.AllowDirectMessages.Trim();
        if (request.ShowOnlineStatus.HasValue) user.ShowOnlineStatus = request.ShowOnlineStatus.Value;
        if (request.ShowLastSeen.HasValue) user.ShowLastSeen = request.ShowLastSeen.Value;

        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new
        {
            user.Id,
            user.DisplayName,
            user.Email,
            user.AvatarUrl,
            user.CoverPhotoUrl,
            user.Bio,
            user.Country,
            user.Username,
            user.NormalizedUsername,
            user.Profession,
            user.Company,
            user.SkillsJson,
            user.WebsiteUrl,
            user.SocialLinksJson,
            user.IsPrivateProfile,
            user.AllowDirectMessages,
            user.ShowOnlineStatus,
            user.ShowLastSeen,
            user.PreferredSourceLanguage,
            user.PreferredTargetLanguage
        });
    }

    [HttpGet("{id:guid}/content/{tab}")]
    public async Task<IActionResult> GetUserContent(Guid id, string tab, CancellationToken cancellationToken)
    {
        switch (tab.ToLower())
        {
            case "posts":
                var posts = await dbContext.ChannelPosts
                    .AsNoTracking()
                    .Where(p => p.AuthorId == id)
                    .OrderByDescending(p => p.CreatedAt)
                    .Select(p => new
                    {
                        p.Id,
                        p.AuthorId,
                        AuthorName = p.Author != null ? p.Author.DisplayName : "User",
                        AuthorAvatar = p.Author != null ? (p.Author.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : "https://i.pravatar.cc/150?img=3",
                        p.Content,
                        p.ImageUrl,
                        p.MediaUrlsJson,
                        p.PostType,
                        p.PollDataJson,
                        p.LocationName,
                        p.FilterConfig,
                        p.OriginalLanguage,
                        p.LikesCount,
                        p.CommentsCount,
                        p.SharesCount,
                        p.CreatedAt
                    })
                    .ToListAsync(cancellationToken);
                return Ok(posts);

            case "quick":
            case "shorts":
                var shorts = await dbContext.VideoItems
                    .AsNoTracking()
                    .Where(v => v.AuthorId == id && v.VideoType.ToLower() == "quick")
                    .OrderByDescending(v => v.CreatedAt)
                    .ToListAsync(cancellationToken);
                return Ok(shorts);

            case "videos":
            case "full":
                var videos = await dbContext.VideoItems
                    .AsNoTracking()
                    .Where(v => v.AuthorId == id && v.VideoType.ToLower() == "full")
                    .OrderByDescending(v => v.CreatedAt)
                    .ToListAsync(cancellationToken);
                return Ok(videos);

            case "live":
                var liveStreams = await dbContext.LiveStreams
                    .AsNoTracking()
                    .Where(l => l.HostUserId == id)
                    .OrderByDescending(l => l.StartedAt)
                    .ToListAsync(cancellationToken);
                return Ok(liveStreams);

            case "photos":
                var photos = await dbContext.ChannelPosts
                    .AsNoTracking()
                    .Where(p => p.AuthorId == id && (!string.IsNullOrEmpty(p.ImageUrl) || !string.IsNullOrEmpty(p.MediaUrlsJson)))
                    .OrderByDescending(p => p.CreatedAt)
                    .Select(p => new { p.Id, p.ImageUrl, p.MediaUrlsJson, p.CreatedAt })
                    .ToListAsync(cancellationToken);
                return Ok(photos);

            default:
                return BadRequest("Invalid tab specified.");
        }
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}
