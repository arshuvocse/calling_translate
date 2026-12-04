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
public sealed class UsersController(
    IApplicationDbContext dbContext,
    IUsernameValidator usernameValidator,
    IPasswordHasher? passwordHasher = null) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetUsers(CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();
        var users = await dbContext.Users
            .Where(x => !x.IsDeactivated && x.DisplayName != "Deleted User")
            .OrderBy(x => x.DisplayName)
            .Select(x => new UserProfileResponse(
                x.Id,
                x.DisplayName,
                x.Email,
                x.PreferredSourceLanguage,
                x.PreferredTargetLanguage,
                x.AvatarUrl,
                x.CoverPhotoUrl,
                x.Bio ?? string.Empty,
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
                x.ShowLastSeen,
                x.PhoneNumber,
                x.Latitude,
                x.Longitude,
                x.Role
            ))
            .ToListAsync(cancellationToken);

        return Ok(users);
    }

    [HttpGet("lookup-by-phone")]
    public async Task<IActionResult> LookupByPhone([FromQuery] string? phone, CancellationToken cancellationToken)
    {
        var normalizedPhone = NormalizePhone(phone) ?? string.Empty;
        if (string.IsNullOrEmpty(normalizedPhone))
        {
            return Ok(new { found = false, normalizedPhone = string.Empty });
        }

        var user = await dbContext.Users
            .AsNoTracking()
            .Where(x => !x.IsDeactivated && x.DisplayName != "Deleted User" && x.PhoneNumber == normalizedPhone)
            .Select(x => new
            {
                found = true,
                normalizedPhone,
                id = x.Id,
                userId = x.Id,
                displayName = x.DisplayName,
                username = x.Username ?? ("@" + x.DisplayName.ToLower().Replace(" ", "")),
                phoneNumber = x.PhoneNumber,
                avatarUrl = x.AvatarUrl,
                isVerified = x.IsVerified,
                preferredSourceLanguage = x.PreferredSourceLanguage,
                preferredTargetLanguage = x.PreferredTargetLanguage,
                country = x.Country ?? "Bangladesh"
            })
            .FirstOrDefaultAsync(cancellationToken);

        if (user is null)
        {
            return Ok(new { found = false, normalizedPhone });
        }

        return Ok(user);
    }

    [HttpPut("location")]
    public async Task<IActionResult> UpdateLocation([FromBody] UpdateUserLocationRequest request, CancellationToken cancellationToken)
    {
        if (!request.Latitude.HasValue || !request.Longitude.HasValue ||
            double.IsNaN(request.Latitude.Value) || double.IsInfinity(request.Latitude.Value) ||
            double.IsNaN(request.Longitude.Value) || double.IsInfinity(request.Longitude.Value) ||
            request.Latitude.Value < -90 || request.Latitude.Value > 90 ||
            request.Longitude.Value < -180 || request.Longitude.Value > 180)
        {
            return BadRequest("Valid latitude (-90..90) and longitude (-180..180) are required.");
        }

        var userId = GetUserId();
        var user = await dbContext.Users
            .FirstOrDefaultAsync(x => x.Id == userId && !x.IsDeactivated && x.DisplayName != "Deleted User", cancellationToken);
        if (user is null) return NotFound("User not found.");

        user.Latitude = request.Latitude.Value;
        user.Longitude = request.Longitude.Value;
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new
        {
            updated = true,
            latitude = user.Latitude,
            longitude = user.Longitude
        });
    }

    [HttpGet("nearby")]
    [AllowAnonymous]
    public async Task<IActionResult> GetNearbyUsers(
        [FromQuery] double? lat = 22.3836,
        [FromQuery] double? lng = 91.7883,
        CancellationToken cancellationToken = default)
    {
        var users = await dbContext.Users
            .Where(x => !x.IsDeactivated && x.DisplayName != "Deleted User")
            .OrderBy(x => x.DisplayName)
            .Take(25)
            .Select(x => new
            {
                Id = x.Id,
                Name = x.DisplayName,
                Username = x.Username ?? ("@" + x.DisplayName.ToLower().Replace(" ", "")),
                AvatarUrl = x.AvatarUrl,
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
        var user = await dbContext.Users
            .FirstOrDefaultAsync(x => x.Id == userId && !x.IsDeactivated && x.DisplayName != "Deleted User", cancellationToken);
        if (user is null) return NotFound("User not found.");

        var followersCount = await dbContext.UserFollowers.CountAsync(f => f.FollowingUserId == userId, cancellationToken);
        var followingCount = await dbContext.UserFollowers.CountAsync(f => f.FollowerUserId == userId, cancellationToken);
        var friendsCount = await dbContext.FriendRequests.CountAsync(f => f.Status == "Accepted" && (f.SenderUserId == userId || f.ReceiverUserId == userId), cancellationToken);
        var postsCount = await dbContext.ChannelPosts.CountAsync(p => p.AuthorId == userId, cancellationToken);
        var videosCount = await dbContext.VideoItems.CountAsync(v => v.AuthorId == userId, cancellationToken);
        var liveStreamsCount = await dbContext.LiveStreams.CountAsync(l => l.HostUserId == userId, cancellationToken);

        var dto = new UserProfileResponse(
            user.Id,
            user.DisplayName,
            user.Email,
            user.PreferredSourceLanguage,
            user.PreferredTargetLanguage,
            user.AvatarUrl,
            user.CoverPhotoUrl,
            user.Bio ?? string.Empty,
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
            user.ShowLastSeen,
            user.PhoneNumber,
            user.Latitude,
            user.Longitude,
            user.Role
        );

        return Ok(dto);
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetUserProfile(Guid id, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();
        var user = await dbContext.Users
            .FirstOrDefaultAsync(x => x.Id == id && !x.IsDeactivated && x.DisplayName != "Deleted User", cancellationToken);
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

        var dto = new UserProfileResponse(
            user.Id,
            user.DisplayName,
            user.Email,
            user.PreferredSourceLanguage,
            user.PreferredTargetLanguage,
            user.AvatarUrl,
            user.CoverPhotoUrl,
            user.Bio ?? string.Empty,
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
            user.ShowLastSeen,
            user.PhoneNumber,
            user.Latitude,
            user.Longitude,
            user.Role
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

        var user = await dbContext.Users
            .FirstOrDefaultAsync(u => u.NormalizedUsername == normalized && !u.IsDeactivated && u.DisplayName != "Deleted User", cancellationToken);
        if (user is null) return NotFound($"User with username '@{normalized}' not found.");

        var followersCount = await dbContext.UserFollowers.CountAsync(f => f.FollowingUserId == user.Id, cancellationToken);
        var followingCount = await dbContext.UserFollowers.CountAsync(f => f.FollowerUserId == user.Id, cancellationToken);
        var friendsCount = await dbContext.FriendRequests.CountAsync(f => f.Status == "Accepted" && (f.SenderUserId == user.Id || f.ReceiverUserId == user.Id), cancellationToken);
        var postsCount = await dbContext.ChannelPosts.CountAsync(p => p.AuthorId == user.Id, cancellationToken);
        var videosCount = await dbContext.VideoItems.CountAsync(v => v.AuthorId == user.Id, cancellationToken);
        var liveStreamsCount = await dbContext.LiveStreams.CountAsync(l => l.HostUserId == user.Id, cancellationToken);

        var isFollowing = currentUserId != Guid.Empty && await dbContext.UserFollowers.AnyAsync(f => f.FollowerUserId == currentUserId && f.FollowingUserId == user.Id, cancellationToken);
        var isFriend = currentUserId != Guid.Empty && await dbContext.FriendRequests.AnyAsync(f => f.Status == "Accepted" && ((f.SenderUserId == currentUserId && f.ReceiverUserId == user.Id) || (f.SenderUserId == user.Id && f.ReceiverUserId == currentUserId)), cancellationToken);
        var reqStatus = currentUserId != Guid.Empty
            ? await dbContext.FriendRequests
                .Where(f => (f.SenderUserId == currentUserId && f.ReceiverUserId == user.Id) || (f.SenderUserId == user.Id && f.ReceiverUserId == currentUserId))
                .Select(f => f.Status)
                .FirstOrDefaultAsync(cancellationToken) ?? "None"
            : "None";

        var dto = new UserProfileResponse(
            user.Id,
            user.DisplayName,
            user.Email,
            user.PreferredSourceLanguage,
            user.PreferredTargetLanguage,
            user.AvatarUrl,
            user.CoverPhotoUrl,
            user.Bio ?? string.Empty,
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
            user.ShowLastSeen,
            user.PhoneNumber,
            user.Latitude,
            user.Longitude,
            user.Role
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
            user.PreferredTargetLanguage,
            user.PhoneNumber,
            user.IsVerified,
            user.Latitude,
            user.Longitude,
            user.Role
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
                        AuthorAvatar = p.Author != null ? p.Author.AvatarUrl : null,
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

    [HttpGet("settings")]
    public async Task<IActionResult> GetSettings(CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(x => x.Id == userId, cancellationToken);
        if (user is null) return NotFound("User not found.");

        return Ok(new
        {
            user.Id,
            user.Email,
            user.IsPrivateProfile,
            user.AllowDirectMessages,
            user.ShowOnlineStatus,
            user.ShowLastSeen,
            user.TwoFactorEnabled,
            user.NotificationSettingsJson,
            user.PreferredSourceLanguage,
            user.PreferredTargetLanguage,
            user.LastLoginAt
        });
    }

    [HttpPut("settings")]
    [HttpPost("settings")]
    public async Task<IActionResult> UpdateSettings([FromBody] UpdateUserSettingsRequest request, CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Id == userId, cancellationToken);
        if (user is null) return NotFound("User not found.");

        if (request.IsPrivateProfile.HasValue) user.IsPrivateProfile = request.IsPrivateProfile.Value;
        if (!string.IsNullOrWhiteSpace(request.AllowDirectMessages)) user.AllowDirectMessages = request.AllowDirectMessages.Trim();
        if (request.ShowOnlineStatus.HasValue) user.ShowOnlineStatus = request.ShowOnlineStatus.Value;
        if (request.ShowLastSeen.HasValue) user.ShowLastSeen = request.ShowLastSeen.Value;
        if (request.TwoFactorEnabled.HasValue) user.TwoFactorEnabled = request.TwoFactorEnabled.Value;
        if (request.NotificationSettingsJson != null) user.NotificationSettingsJson = request.NotificationSettingsJson.Trim();

        await dbContext.SaveChangesAsync(cancellationToken);
        return Ok(new
        {
            user.IsPrivateProfile,
            user.AllowDirectMessages,
            user.ShowOnlineStatus,
            user.ShowLastSeen,
            user.TwoFactorEnabled,
            user.NotificationSettingsJson
        });
    }

    [HttpPost("change-password")]
    public async Task<IActionResult> ChangePassword([FromBody] ChangePasswordRequest request, CancellationToken cancellationToken)
    {
        if (passwordHasher == null)
            return StatusCode(500, "Password service unavailable.");
        if (string.IsNullOrWhiteSpace(request.CurrentPassword) || string.IsNullOrWhiteSpace(request.NewPassword) || request.NewPassword.Length < 6)
            return BadRequest("Current password and a new password of at least 6 characters are required.");

        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Id == userId, cancellationToken);
        if (user is null) return NotFound("User not found.");

        if (!passwordHasher.Verify(request.CurrentPassword, user.PasswordHash))
            return BadRequest("Current password is incorrect.");

        user.PasswordHash = passwordHasher.Hash(request.NewPassword);
        await dbContext.SaveChangesAsync(cancellationToken);
        return Ok(new { message = "Password updated successfully." });
    }

    [HttpGet("activity-log")]
    public async Task<IActionResult> GetActivityLog([FromQuery] int limit = 30, CancellationToken cancellationToken = default)
    {
        var userId = GetUserId();
        var take = Math.Clamp(limit, 1, 100);

        var posts = await dbContext.ChannelPosts
            .AsNoTracking()
            .Where(p => p.AuthorId == userId)
            .OrderByDescending(p => p.CreatedAt)
            .Take(take)
            .Select(p => new UserActivityEntryDto(p.Id, "Post", "Published a post", p.Content, p.CreatedAt))
            .ToListAsync(cancellationToken);

        var comments = await dbContext.PostComments
            .AsNoTracking()
            .Where(c => c.UserId == userId)
            .OrderByDescending(c => c.CreatedAt)
            .Take(take)
            .Select(c => new UserActivityEntryDto(c.Id, "Comment", "Commented on a post", c.Content, c.CreatedAt))
            .ToListAsync(cancellationToken);

        var translations = await dbContext.TranslationLogs
            .AsNoTracking()
            .Where(t => t.SenderUserId == userId)
            .OrderByDescending(t => t.CreatedAt)
            .Take(take)
            .Select(t => new UserActivityEntryDto(t.Id, "Translation", $"Translated {t.SourceLanguage} → {t.TargetLanguage}", t.TranslatedText, t.CreatedAt.UtcDateTime))
            .ToListAsync(cancellationToken);

        var combined = posts
            .Concat(comments)
            .Concat(translations)
            .OrderByDescending(x => x.CreatedAt)
            .Take(take)
            .ToList();

        return Ok(combined);
    }

    [HttpPost("deactivate")]
    public async Task<IActionResult> DeactivateAccount([FromBody] DeactivateAccountRequest? request, CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Id == userId, cancellationToken);
        if (user is null) return NotFound("User not found.");

        user.IsDeactivated = true;
        user.ShowOnlineStatus = false;
        await dbContext.SaveChangesAsync(cancellationToken);
        return Ok(new { isDeactivated = true, reason = request?.Reason, message = "Account deactivated." });
    }

    [HttpDelete("me")]
    public async Task<IActionResult> DeleteMyAccount(CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(x => x.Id == userId, cancellationToken);
        if (user is null) return NotFound("User not found.");

        user.IsDeactivated = true;
        user.ShowOnlineStatus = false;
        user.ShowLastSeen = false;
        user.DisplayName = "Deleted User";
        user.Bio = null;
        user.AvatarUrl = null;
        user.CoverPhotoUrl = null;
        user.Email = $"deleted_{user.Id:N}@deleted.local";
        user.Username = null;
        user.NormalizedUsername = null;
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new { deleted = true, message = "Account deleted and anonymized." });
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }

    private static string? NormalizePhone(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        var trimmed = raw.Trim();
        var hasPlus = trimmed.StartsWith('+');
        var digits = new string(trimmed.Where(char.IsDigit).ToArray());
        if (string.IsNullOrEmpty(digits)) return null;
        return hasPlus ? "+" + digits : digits;
    }
}

public record UpdateUserLocationRequest(double? Latitude, double? Longitude);

public record UserProfileResponse(
    Guid Id,
    string DisplayName,
    string Email,
    string PreferredSourceLanguage,
    string PreferredTargetLanguage,
    string? AvatarUrl,
    string? CoverPhotoUrl,
    string? Bio,
    string? Country,
    string? Username,
    bool IsVerified,
    int FollowersCount,
    int FollowingCount,
    int FriendsCount,
    int PostsCount,
    int VideosCount,
    int LiveStreamsCount,
    bool IsFollowing,
    bool IsFriend,
    string FriendRequestStatus,
    DateTimeOffset CreatedAt,
    string? Profession = null,
    string? Company = null,
    string? SkillsJson = null,
    string? WebsiteUrl = null,
    string? SocialLinksJson = null,
    bool IsPrivateProfile = false,
    string AllowDirectMessages = "Everyone",
    bool ShowOnlineStatus = true,
    bool ShowLastSeen = true,
    string? PhoneNumber = null,
    double? Latitude = null,
    double? Longitude = null,
    string Role = "User"
);

public record UpdateUserSettingsRequest(
    bool? IsPrivateProfile = null,
    string? AllowDirectMessages = null,
    bool? ShowOnlineStatus = null,
    bool? ShowLastSeen = null,
    bool? TwoFactorEnabled = null,
    string? NotificationSettingsJson = null
);

public record ChangePasswordRequest(string CurrentPassword, string NewPassword);
public record DeactivateAccountRequest(string? Reason = null);
public record UserActivityEntryDto(Guid Id, string ActivityType, string Title, string Details, DateTime CreatedAt);
