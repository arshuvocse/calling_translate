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
[Route("api/social")]
[Authorize]
public sealed class SocialRelationsController(IApplicationDbContext dbContext) : ControllerBase
{
    // 1. Follow / Unfollow User
    [HttpPost("follow/{userId:guid}")]
    public async Task<IActionResult> ToggleFollow(Guid userId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        if (currentUserId == userId) return BadRequest("Cannot follow yourself.");

        var targetUser = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        var currentUser = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == currentUserId, ct);
        if (targetUser == null || currentUser == null) return NotFound("User not found.");

        var existing = await dbContext.UserFollowers.FirstOrDefaultAsync(f => f.FollowerUserId == currentUserId && f.FollowingUserId == userId, ct);
        if (existing != null)
        {
            dbContext.UserFollowers.Remove(existing);
            targetUser.FollowersCount = Math.Max(0, targetUser.FollowersCount - 1);
            currentUser.FollowingCount = Math.Max(0, currentUser.FollowingCount - 1);
            await dbContext.SaveChangesAsync(ct);
            return Ok(new { isFollowing = false, followersCount = targetUser.FollowersCount });
        }

        dbContext.UserFollowers.Add(new UserFollower { FollowerUserId = currentUserId, FollowingUserId = userId });
        targetUser.FollowersCount++;
        currentUser.FollowingCount++;

        dbContext.Notifications.Add(new NotificationItem
        {
            UserId = userId,
            ActorUserId = currentUserId,
            Type = "Follow",
            Category = "Social",
            Title = "New Follower",
            Body = $"{currentUser.DisplayName} started following you.",
            TargetType = "User",
            TargetId = currentUserId,
            DeepLinkUrl = $"/users/{currentUserId}",
            CreatedAt = DateTime.UtcNow
        });

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { isFollowing = true, followersCount = targetUser.FollowersCount });
    }

    // 2. Subscribe / Unsubscribe Channel
    [HttpPost("subscribe/{channelId:guid}")]
    public async Task<IActionResult> ToggleSubscribe(Guid channelId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var channel = await dbContext.Channels.FirstOrDefaultAsync(c => c.Id == channelId, ct);
        var currentUser = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == currentUserId, ct);
        if (channel == null || currentUser == null) return NotFound("Channel not found.");

        var existing = await dbContext.ChannelSubscribers.FirstOrDefaultAsync(s => s.ChannelId == channelId && s.SubscriberUserId == currentUserId, ct);
        if (existing != null)
        {
            dbContext.ChannelSubscribers.Remove(existing);
            channel.SubscribersCount = Math.Max(0, channel.SubscribersCount - 1);
            await dbContext.SaveChangesAsync(ct);
            return Ok(new { isSubscribed = false, subscribersCount = channel.SubscribersCount });
        }

        dbContext.ChannelSubscribers.Add(new ChannelSubscriber { ChannelId = channelId, SubscriberUserId = currentUserId });
        channel.SubscribersCount++;

        dbContext.Notifications.Add(new NotificationItem
        {
            UserId = channel.UserId,
            ActorUserId = currentUserId,
            Type = "Subscribe",
            Category = "Social",
            Title = "New Subscriber",
            Body = $"{currentUser.DisplayName} subscribed to your channel {channel.Name}.",
            TargetType = "Channel",
            TargetId = channel.Id,
            DeepLinkUrl = $"/channels/{channel.Id}",
            CreatedAt = DateTime.UtcNow
        });

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { isSubscribed = true, subscribersCount = channel.SubscribersCount });
    }

    [HttpPost("subscribe/{channelId:guid}/bell")]
    public async Task<IActionResult> SetBellPreference(Guid channelId, [FromBody] SetBellPreferenceRequest request, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var sub = await dbContext.ChannelSubscribers
            .FirstOrDefaultAsync(s => s.ChannelId == channelId && s.SubscriberUserId == currentUserId, ct);

        if (sub == null)
        {
            sub = new ChannelSubscriber
            {
                ChannelId = channelId,
                SubscriberUserId = currentUserId,
                BellPreference = string.IsNullOrWhiteSpace(request.BellPreference) ? "All" : request.BellPreference
            };
            dbContext.ChannelSubscribers.Add(sub);
            var channel = await dbContext.Channels.FirstOrDefaultAsync(c => c.Id == channelId, ct);
            if (channel != null) channel.SubscribersCount++;
        }
        else
        {
            sub.BellPreference = string.IsNullOrWhiteSpace(request.BellPreference) ? "All" : request.BellPreference;
        }

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { channelId, bellPreference = sub.BellPreference });
    }

    [HttpGet("subscribe/{channelId:guid}/bell")]
    public async Task<IActionResult> GetBellPreference(Guid channelId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var sub = await dbContext.ChannelSubscribers
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.ChannelId == channelId && s.SubscriberUserId == currentUserId, ct);

        return Ok(new {
            channelId,
            isSubscribed = sub != null,
            bellPreference = sub?.BellPreference ?? "None"
        });
    }

    // 3. Friend Request Management
    [HttpPost("friends/request/{targetUserId:guid}")]
    public async Task<IActionResult> SendFriendRequest(Guid targetUserId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        if (currentUserId == targetUserId) return BadRequest("Cannot friend yourself.");

        var existing = await dbContext.FriendRequests
            .FirstOrDefaultAsync(f => (f.SenderUserId == currentUserId && f.ReceiverUserId == targetUserId) || (f.SenderUserId == targetUserId && f.ReceiverUserId == currentUserId), ct);

        if (existing != null)
        {
            if (existing.Status == "Accepted") return Ok(new { status = "Accepted", message = "Already friends." });
            if (existing.Status == "Pending") return Ok(new { status = "Pending", message = "Friend request already pending." });

            existing.SenderUserId = currentUserId;
            existing.ReceiverUserId = targetUserId;
            existing.Status = "Pending";
            existing.CreatedAt = DateTime.UtcNow;
            existing.RespondedAt = null;
        }
        else
        {
            var req = new FriendRequest
            {
                SenderUserId = currentUserId,
                ReceiverUserId = targetUserId,
                Status = "Pending",
                CreatedAt = DateTime.UtcNow
            };
            dbContext.FriendRequests.Add(req);
        }

        var currentUser = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == currentUserId, ct);
        dbContext.Notifications.Add(new NotificationItem
        {
            UserId = targetUserId,
            ActorUserId = currentUserId,
            Type = "FriendRequest",
            Category = "Social",
            Title = "Friend Request",
            Body = $"{currentUser?.DisplayName ?? "Someone"} sent you a friend request.",
            TargetType = "User",
            TargetId = currentUserId,
            DeepLinkUrl = $"/users/{currentUserId}",
            CreatedAt = DateTime.UtcNow
        });

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { status = "Pending", message = "Friend request sent." });
    }

    [HttpPost("friends/accept/{senderUserId:guid}")]
    public async Task<IActionResult> AcceptFriendRequest(Guid senderUserId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var req = await dbContext.FriendRequests
            .FirstOrDefaultAsync(f => f.SenderUserId == senderUserId && f.ReceiverUserId == currentUserId && f.Status == "Pending", ct);

        if (req == null) return NotFound("Pending friend request not found.");

        req.Status = "Accepted";
        req.RespondedAt = DateTime.UtcNow;

        var user1 = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == currentUserId, ct);
        var user2 = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == senderUserId, ct);
        if (user1 != null) user1.FriendsCount++;
        if (user2 != null) user2.FriendsCount++;

        dbContext.Notifications.Add(new NotificationItem
        {
            UserId = senderUserId,
            ActorUserId = currentUserId,
            Type = "FriendAccept",
            Category = "Social",
            Title = "Friend Request Accepted",
            Body = $"{user1?.DisplayName ?? "User"} accepted your friend request.",
            TargetType = "User",
            TargetId = currentUserId,
            DeepLinkUrl = $"/users/{currentUserId}",
            CreatedAt = DateTime.UtcNow
        });

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { status = "Accepted", message = "Friend request accepted." });
    }

    [HttpPost("friends/reject/{senderUserId:guid}")]
    public async Task<IActionResult> RejectFriendRequest(Guid senderUserId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var req = await dbContext.FriendRequests
            .FirstOrDefaultAsync(f => f.SenderUserId == senderUserId && f.ReceiverUserId == currentUserId && f.Status == "Pending", ct);

        if (req == null) return NotFound("Pending friend request not found.");

        req.Status = "Rejected";
        req.RespondedAt = DateTime.UtcNow;
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { status = "Rejected", message = "Friend request rejected." });
    }

    [HttpDelete("friends/request/{targetUserId:guid}")]
    public async Task<IActionResult> CancelFriendRequest(Guid targetUserId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var req = await dbContext.FriendRequests
            .FirstOrDefaultAsync(f => f.SenderUserId == currentUserId && f.ReceiverUserId == targetUserId && f.Status == "Pending", ct);

        if (req == null) return NotFound("Pending friend request not found.");

        dbContext.FriendRequests.Remove(req);
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { status = "Cancelled", message = "Friend request cancelled." });
    }

    [HttpDelete("friends/{friendUserId:guid}")]
    public async Task<IActionResult> Unfriend(Guid friendUserId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var acceptedRequests = await dbContext.FriendRequests
            .Where(f => f.Status == "Accepted" &&
                        ((f.SenderUserId == currentUserId && f.ReceiverUserId == friendUserId) ||
                         (f.SenderUserId == friendUserId && f.ReceiverUserId == currentUserId)))
            .ToListAsync(ct);

        if (acceptedRequests.Count == 0) return NotFound("Friendship not found.");

        dbContext.FriendRequests.RemoveRange(acceptedRequests);

        var user1 = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == currentUserId, ct);
        var user2 = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == friendUserId, ct);
        if (user1 != null) user1.FriendsCount = Math.Max(0, user1.FriendsCount - 1);
        if (user2 != null) user2.FriendsCount = Math.Max(0, user2.FriendsCount - 1);

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { isFriend = false, status = "None", message = "Unfriended successfully." });
    }

    [HttpGet("friends/requests")]
    public async Task<IActionResult> GetFriendRequests(CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var myFriendIds = (await dbContext.FriendRequests
            .AsNoTracking()
            .Where(f => (f.ReceiverUserId == currentUserId || f.SenderUserId == currentUserId) && f.Status == "Accepted")
            .Select(f => f.SenderUserId == currentUserId ? f.ReceiverUserId : f.SenderUserId)
            .Distinct()
            .ToListAsync(ct)).ToHashSet();

        var rawRequests = await dbContext.FriendRequests
            .AsNoTracking()
            .Where(f => f.ReceiverUserId == currentUserId && f.Status == "Pending")
            .OrderByDescending(f => f.CreatedAt)
            .Include(f => f.SenderUser)
            .ToListAsync(ct);

        var senderIds = rawRequests.Select(r => r.SenderUserId).Distinct().ToList();
        var senderFriendPairs = senderIds.Count > 0
            ? await dbContext.FriendRequests
                .AsNoTracking()
                .Where(f => f.Status == "Accepted" && (senderIds.Contains(f.SenderUserId) || senderIds.Contains(f.ReceiverUserId)))
                .Select(f => new { f.SenderUserId, f.ReceiverUserId })
                .ToListAsync(ct)
            : [];

        var requests = rawRequests.Select(f =>
        {
            var theirFriends = senderFriendPairs
                .Where(p => p.SenderUserId == f.SenderUserId || p.ReceiverUserId == f.SenderUserId)
                .Select(p => p.SenderUserId == f.SenderUserId ? p.ReceiverUserId : p.SenderUserId)
                .ToHashSet();
            var mutualCount = myFriendIds.Intersect(theirFriends).Count();

            return new
            {
                id = f.Id,
                senderUserId = f.SenderUserId,
                displayName = f.SenderUser != null ? f.SenderUser.DisplayName : "User",
                avatarUrl = f.SenderUser?.AvatarUrl,
                createdAt = f.CreatedAt,
                mutualFriendsCount = mutualCount,
                status = f.Status
            };
        }).ToList();

        return Ok(requests);
    }

    private async Task<List<object>> LoadAcceptedFriendDtosAsync(Guid currentUserId, bool onlyOnline, CancellationToken ct)
    {
        var friendIds = await dbContext.FriendRequests
            .AsNoTracking()
            .Where(f => (f.ReceiverUserId == currentUserId || f.SenderUserId == currentUserId) && f.Status == "Accepted")
            .Select(f => f.SenderUserId == currentUserId ? f.ReceiverUserId : f.SenderUserId)
            .Distinct()
            .ToListAsync(ct);

        if (friendIds.Count == 0)
        {
            return new List<object>();
        }

        return await dbContext.Users
            .AsNoTracking()
            .Where(u => friendIds.Contains(u.Id) && (!onlyOnline || u.ShowOnlineStatus))
            .Select(u => (object)new
            {
                id = u.Id,
                displayName = u.DisplayName,
                email = u.Email,
                preferredSourceLanguage = u.PreferredSourceLanguage,
                preferredTargetLanguage = u.PreferredTargetLanguage,
                avatarUrl = u.AvatarUrl,
                bio = u.Bio,
                country = u.Country,
                username = u.Username,
                isVerified = u.IsVerified,
                showOnlineStatus = u.ShowOnlineStatus,
                isFriend = true,
                friendRequestStatus = "Accepted"
            })
            .ToListAsync(ct);
    }

    [HttpGet("friends/list")]
    public async Task<IActionResult> GetFriendsList(CancellationToken ct = default)
    {
        var accepted = await LoadAcceptedFriendDtosAsync(GetUserId(), onlyOnline: false, ct);
        return Ok(accepted);
    }

    [HttpGet("friends/suggestions")]
    [HttpGet("friends/suggested")]
    public async Task<IActionResult> GetFriendSuggestions(CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var allRelations = await dbContext.FriendRequests
            .AsNoTracking()
            .Where(f => f.ReceiverUserId == currentUserId || f.SenderUserId == currentUserId)
            .Select(f => new { f.SenderUserId, f.ReceiverUserId, f.Status })
            .ToListAsync(ct);

        var existingFriendIds = allRelations
            .Select(f => f.SenderUserId == currentUserId ? f.ReceiverUserId : f.SenderUserId)
            .ToList();

        var myAcceptedFriends = allRelations
            .Where(f => f.Status == "Accepted")
            .Select(f => f.SenderUserId == currentUserId ? f.ReceiverUserId : f.SenderUserId)
            .ToHashSet();

        var candidateUsers = await dbContext.Users
            .AsNoTracking()
            .Where(u => u.Id != currentUserId && !existingFriendIds.Contains(u.Id) && !u.IsDeactivated && u.DisplayName != "Deleted User")
            .Take(25)
            .ToListAsync(ct);

        var candidateIds = candidateUsers.Select(u => u.Id).ToList();
        var candidatePairs = candidateIds.Count > 0
            ? await dbContext.FriendRequests
                .AsNoTracking()
                .Where(f => f.Status == "Accepted" && (candidateIds.Contains(f.SenderUserId) || candidateIds.Contains(f.ReceiverUserId)))
                .Select(f => new { f.SenderUserId, f.ReceiverUserId })
                .ToListAsync(ct)
            : [];

        var suggestions = candidateUsers.Select(u =>
        {
            var theirFriends = candidatePairs
                .Where(p => p.SenderUserId == u.Id || p.ReceiverUserId == u.Id)
                .Select(p => p.SenderUserId == u.Id ? p.ReceiverUserId : p.SenderUserId)
                .ToHashSet();
            return new
            {
                id = u.Id,
                displayName = u.DisplayName,
                username = u.Username ?? ("@" + u.DisplayName.ToLower().Replace(" ", "")),
                avatarUrl = u.AvatarUrl,
                mutualFriendsCount = myAcceptedFriends.Intersect(theirFriends).Count(),
                isOnline = u.ShowOnlineStatus,
                country = u.Country ?? "Global",
                preferredSourceLanguage = u.PreferredSourceLanguage ?? "bn-BD"
            };
        }).ToList();
        return Ok(suggestions);
    }

    [HttpGet("friends/nearby")]
    public async Task<IActionResult> GetNearbyFriends(
        [FromQuery] double? lat = null,
        [FromQuery] double? lng = null,
        [FromQuery] double? radiusKm = null,
        CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var currentUser = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == currentUserId, ct);
        var userCountry = currentUser?.Country ?? "Bangladesh";
        var callerLat = lat ?? currentUser?.Latitude;
        var callerLng = lng ?? currentUser?.Longitude;

        var relations = await dbContext.FriendRequests
            .AsNoTracking()
            .Where(f => f.ReceiverUserId == currentUserId || f.SenderUserId == currentUserId)
            .Select(f => new { f.SenderUserId, f.ReceiverUserId, f.Status })
            .ToListAsync(ct);

        var candidates = await dbContext.Users
            .AsNoTracking()
            .Where(u => u.Id != currentUserId && !u.IsDeactivated && u.DisplayName != "Deleted User")
            .Select(u => new
            {
                u.Id,
                u.DisplayName,
                u.Username,
                u.AvatarUrl,
                u.Bio,
                u.Country,
                u.PreferredSourceLanguage,
                u.IsVerified,
                u.ShowOnlineStatus,
                u.Latitude,
                u.Longitude
            })
            .ToListAsync(ct);

        var computed = candidates.Select(u =>
        {
            double? distanceKm = (callerLat.HasValue && callerLng.HasValue && u.Latitude.HasValue && u.Longitude.HasValue)
                ? CalculateHaversineKm(callerLat.Value, callerLng.Value, u.Latitude.Value, u.Longitude.Value)
                : null;

            var userRelations = relations
                .Where(f => f.SenderUserId == u.Id || f.ReceiverUserId == u.Id)
                .ToList();

            var isFriend = userRelations.Any(f => f.Status == "Accepted");
            var friendRequestStatus = isFriend
                ? "Friends"
                : userRelations.Any(f => f.Status == "Pending" && f.SenderUserId == currentUserId)
                    ? "PendingSent"
                    : userRelations.Any(f => f.Status == "Pending" && f.ReceiverUserId == currentUserId)
                        ? "PendingReceived"
                        : "None";

            return new
            {
                id = u.Id,
                displayName = u.DisplayName,
                username = u.Username ?? ("@" + u.DisplayName.ToLower().Replace(" ", "")),
                avatarUrl = u.AvatarUrl,
                bio = u.Bio,
                country = u.Country ?? "Bangladesh",
                preferredSourceLanguage = u.PreferredSourceLanguage ?? "bn-BD",
                isVerified = u.IsVerified,
                isFriend,
                friendRequestStatus,
                isOnline = u.ShowOnlineStatus,
                distanceKm
            };
        });

        if (radiusKm.HasValue && radiusKm.Value > 0)
        {
            computed = computed.Where(x => !x.distanceKm.HasValue || x.distanceKm.Value <= radiusKm.Value);
        }

        var nearbyUsers = computed
            .OrderBy(x => x.distanceKm ?? double.MaxValue)
            .ThenByDescending(x => x.country == userCountry)
            .ThenByDescending(x => x.isOnline)
            .Take(30)
            .ToList();

        return Ok(nearbyUsers);
    }

    private static double CalculateHaversineKm(double lat1, double lng1, double lat2, double lng2)
    {
        const double earthRadiusKm = 6371.0;
        var dLat = (lat2 - lat1) * Math.PI / 180.0;
        var dLng = (lng2 - lng1) * Math.PI / 180.0;
        var rLat1 = lat1 * Math.PI / 180.0;
        var rLat2 = lat2 * Math.PI / 180.0;
        var a = Math.Sin(dLat / 2) * Math.Sin(dLat / 2) +
                Math.Cos(rLat1) * Math.Cos(rLat2) *
                Math.Sin(dLng / 2) * Math.Sin(dLng / 2);
        var c = 2 * Math.Atan2(Math.Sqrt(a), Math.Sqrt(1 - a));
        return Math.Round(earthRadiusKm * c, 2);
    }

    [HttpGet("friends/active")]
    public async Task<IActionResult> GetActiveFriends(CancellationToken ct = default)
    {
        var activeFriends = await LoadAcceptedFriendDtosAsync(GetUserId(), onlyOnline: true, ct);
        return Ok(activeFriends);
    }

    // 4. Block / Unblock & Mute
    [HttpGet("blocked")]
    public async Task<IActionResult> GetBlockedUsers(CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var blocked = await dbContext.BlockedUsers
            .AsNoTracking()
            .Where(b => b.UserId == currentUserId)
            .OrderByDescending(b => b.CreatedAt)
            .Join(dbContext.Users.AsNoTracking(),
                b => b.BlockedUserId,
                u => u.Id,
                (b, u) => new
                {
                    id = u.Id,
                    displayName = u.DisplayName,
                    username = u.Username ?? ("@" + u.DisplayName.ToLower().Replace(" ", "")),
                    avatarUrl = u.AvatarUrl,
                    blockedAt = b.CreatedAt
                })
            .ToListAsync(ct);

        return Ok(blocked);
    }

    [HttpGet("followers")]
    public async Task<IActionResult> GetFollowers([FromQuery] Guid? userId = null, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var targetId = userId ?? currentUserId;
        var myFollowing = (await dbContext.UserFollowers
            .AsNoTracking()
            .Where(f => f.FollowerUserId == currentUserId)
            .Select(f => f.FollowingUserId)
            .ToListAsync(ct)).ToHashSet();

        var followers = await dbContext.UserFollowers
            .AsNoTracking()
            .Where(f => f.FollowingUserId == targetId)
            .Join(dbContext.Users.AsNoTracking(),
                f => f.FollowerUserId,
                u => u.Id,
                (f, u) => new
                {
                    id = u.Id,
                    displayName = u.DisplayName,
                    username = u.Username ?? ("@" + u.DisplayName.ToLower().Replace(" ", "")),
                    avatarUrl = u.AvatarUrl,
                    bio = u.Bio,
                    isVerified = u.IsVerified,
                    isFollowingBack = myFollowing.Contains(u.Id),
                    followedAt = f.CreatedAt
                })
            .ToListAsync(ct);

        return Ok(followers);
    }

    [HttpGet("following")]
    public async Task<IActionResult> GetFollowing([FromQuery] Guid? userId = null, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var targetId = userId ?? currentUserId;

        var following = await dbContext.UserFollowers
            .AsNoTracking()
            .Where(f => f.FollowerUserId == targetId)
            .Join(dbContext.Users.AsNoTracking(),
                f => f.FollowingUserId,
                u => u.Id,
                (f, u) => new
                {
                    id = u.Id,
                    displayName = u.DisplayName,
                    username = u.Username ?? ("@" + u.DisplayName.ToLower().Replace(" ", "")),
                    avatarUrl = u.AvatarUrl,
                    bio = u.Bio,
                    isVerified = u.IsVerified,
                    isFollowing = true,
                    followedAt = f.CreatedAt
                })
            .ToListAsync(ct);

        return Ok(following);
    }

    [HttpPost("block/{targetUserId:guid}")]
    public async Task<IActionResult> ToggleBlock(Guid targetUserId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        if (currentUserId == targetUserId) return BadRequest("Cannot block yourself.");

        var existing = await dbContext.BlockedUsers.FirstOrDefaultAsync(b => b.UserId == currentUserId && b.BlockedUserId == targetUserId, ct);
        if (existing != null)
        {
            dbContext.BlockedUsers.Remove(existing);
            await dbContext.SaveChangesAsync(ct);
            return Ok(new { isBlocked = false, message = "User unblocked." });
        }

        dbContext.BlockedUsers.Add(new BlockedUser { UserId = currentUserId, BlockedUserId = targetUserId });
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { isBlocked = true, message = "User blocked." });
    }

    [HttpPost("mute/{targetUserId:guid}")]
    public async Task<IActionResult> ToggleMute(Guid targetUserId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var existing = await dbContext.MutedUsers.FirstOrDefaultAsync(m => m.UserId == currentUserId && m.MutedUserId == targetUserId, ct);
        if (existing != null)
        {
            dbContext.MutedUsers.Remove(existing);
            await dbContext.SaveChangesAsync(ct);
            return Ok(new { isMuted = false, message = "User unmuted." });
        }

        dbContext.MutedUsers.Add(new MutedUser { UserId = currentUserId, MutedUserId = targetUserId });
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { isMuted = true, message = "User muted." });
    }

    // 5. Saved Content (Posts, Shorts, Videos, Live)
    [HttpPost("saved/{contentType}/{contentId:guid}")]
    public async Task<IActionResult> ToggleSaveContent(string contentType, Guid contentId, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var normalizedType = contentType.ToLower() switch
        {
            "post" => "Post",
            "quick" or "short" or "shorts" => "QuickVideo",
            "video" or "full" => "FullVideo",
            "live" => "LiveReplay",
            _ => "Post"
        };

        var existing = await dbContext.SavedContents.FirstOrDefaultAsync(s => s.UserId == currentUserId && s.ContentType == normalizedType && s.ContentId == contentId, ct);
        if (existing != null)
        {
            dbContext.SavedContents.Remove(existing);
            await dbContext.SaveChangesAsync(ct);
            return Ok(new { isSaved = false, message = "Content removed from saved." });
        }

        dbContext.SavedContents.Add(new SavedContent
        {
            UserId = currentUserId,
            ContentType = normalizedType,
            ContentId = contentId,
            CreatedAt = DateTime.UtcNow
        });

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { isSaved = true, message = "Content saved successfully." });
    }

    [HttpGet("saved")]
    public async Task<IActionResult> GetSavedContent([FromQuery] string? category = "All", CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var query = dbContext.SavedContents.AsNoTracking().Where(s => s.UserId == currentUserId);

        if (!string.IsNullOrWhiteSpace(category) && !category.Equals("All", StringComparison.OrdinalIgnoreCase))
        {
            query = query.Where(s => s.ContentType.ToLower() == category.ToLower());
        }

        var savedItems = await query.OrderByDescending(s => s.CreatedAt).ToListAsync(ct);
        return Ok(savedItems);
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) && id != Guid.Empty
            ? id
            : throw new UnauthorizedAccessException("Authenticated user id is missing.");
    }
}
