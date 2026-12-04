using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/pages")]
public sealed class PagesController(IApplicationDbContext dbContext) : ControllerBase
{
    private Guid TryGetUserId()
    {
        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub)
                  ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(sub, out var id) ? id : Guid.Empty;
    }

    private Guid RequireUserId()
    {
        var id = TryGetUserId();
        if (id == Guid.Empty) throw new UnauthorizedAccessException("Authenticated user id is missing.");
        return id;
    }

    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> GetPages(
        [FromQuery] bool mine = false,
        [FromQuery] string? category = null,
        [FromQuery] string? search = null,
        CancellationToken ct = default)
    {
        var currentUserId = TryGetUserId();
        if (mine && currentUserId == Guid.Empty)
            return Unauthorized(new { message = "Authentication required to list your managed pages." });

        var query = dbContext.SocialPages.AsNoTracking().AsQueryable();

        if (mine)
        {
            query = query.Where(p =>
                p.OwnerUserId == currentUserId ||
                p.Admins.Any(a => a.UserId == currentUserId));
        }

        if (!string.IsNullOrWhiteSpace(category) && !category.Equals("All", StringComparison.OrdinalIgnoreCase))
        {
            var cat = category.Trim().ToLowerInvariant();
            query = query.Where(p => p.Category.ToLower().Contains(cat));
        }

        if (!string.IsNullOrWhiteSpace(search))
        {
            var q = search.Trim().ToLowerInvariant();
            query = query.Where(p =>
                p.Name.ToLower().Contains(q) ||
                p.Handle.ToLower().Contains(q) ||
                (p.Bio != null && p.Bio.ToLower().Contains(q)));
        }

        var pages = await query
            .OrderByDescending(p => p.FollowersCount)
            .ThenByDescending(p => p.CreatedAt)
            .Take(100)
            .ToListAsync(ct);

        var pageIds = pages.Select(p => p.Id).ToList();

        HashSet<Guid> followingSet = [];
        HashSet<Guid> adminSet = [];
        if (currentUserId != Guid.Empty && pageIds.Count > 0)
        {
            followingSet = (await dbContext.SocialPageFollowers
                .AsNoTracking()
                .Where(f => f.UserId == currentUserId && pageIds.Contains(f.PageId))
                .Select(f => f.PageId)
                .ToListAsync(ct))
                .ToHashSet();

            adminSet = (await dbContext.SocialPageAdmins
                .AsNoTracking()
                .Where(a => a.UserId == currentUserId && pageIds.Contains(a.PageId))
                .Select(a => a.PageId)
                .ToListAsync(ct))
                .ToHashSet();
        }

        var viewsMap = pageIds.Count > 0
            ? await dbContext.CreatorAnalytics
                .AsNoTracking()
                .Where(a => a.ChannelId.HasValue && pageIds.Contains(a.ChannelId.Value))
                .GroupBy(a => a.ChannelId!.Value)
                .Select(g => new { PageId = g.Key, Views = g.Sum(x => x.ViewsCount) })
                .ToDictionaryAsync(x => x.PageId, x => x.Views, ct)
            : new Dictionary<Guid, long>();

        return Ok(pages.Select(p => ToPageDto(
            p,
            viewsMap.GetValueOrDefault(p.Id, 0),
            followingSet.Contains(p.Id),
            p.OwnerUserId == currentUserId || adminSet.Contains(p.Id))));
    }

    [HttpGet("{id:guid}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetPageById(Guid id, CancellationToken ct = default)
    {
        var page = await dbContext.SocialPages.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (page is null) return NotFound(new { message = "Page not found." });

        // Increment persistent daily view counter in CreatorAnalytics keyed by page Id
        var today = DateTime.UtcNow.Date;
        var analytics = await dbContext.CreatorAnalytics
            .FirstOrDefaultAsync(a => a.ChannelId == id && a.Date == today, ct);

        if (analytics is null)
        {
            analytics = new CreatorAnalyticsRecord
            {
                Id = Guid.NewGuid(),
                ChannelId = id,
                UserId = page.OwnerUserId,
                Date = today,
                ViewsCount = 1
            };
            dbContext.CreatorAnalytics.Add(analytics);
        }
        else
        {
            analytics.ViewsCount++;
        }

        await dbContext.SaveChangesAsync(ct);

        var totalViews = await dbContext.CreatorAnalytics
            .AsNoTracking()
            .Where(a => a.ChannelId == id)
            .SumAsync(a => (long?)a.ViewsCount, ct) ?? 0;

        var posts = await dbContext.SocialPagePosts
            .AsNoTracking()
            .Include(p => p.AuthorUser)
            .Where(p => p.PageId == id)
            .OrderByDescending(p => p.CreatedAt)
            .Take(50)
            .Select(p => new
            {
                p.Id,
                p.PageId,
                p.AuthorUserId,
                AuthorName = p.AuthorUser != null ? p.AuthorUser.DisplayName : page.Name,
                AuthorAvatar = p.AuthorUser != null ? p.AuthorUser.AvatarUrl : page.AvatarUrl,
                p.Content,
                p.MediaUrl,
                p.PostType,
                p.LikesCount,
                p.CommentsCount,
                p.SharesCount,
                p.CreatedAt
            })
            .ToListAsync(ct);

        var adminsCount = await dbContext.SocialPageAdmins.CountAsync(a => a.PageId == id, ct);
        var followersCount = await dbContext.SocialPageFollowers.CountAsync(f => f.PageId == id, ct);

        var currentUserId = TryGetUserId();
        var isFollowing = currentUserId != Guid.Empty && await dbContext.SocialPageFollowers
            .AnyAsync(f => f.PageId == id && f.UserId == currentUserId, ct);
        var isAdmin = currentUserId != Guid.Empty && (
            page.OwnerUserId == currentUserId ||
            await dbContext.SocialPageAdmins.AnyAsync(a => a.PageId == id && a.UserId == currentUserId, ct));

        return Ok(new
        {
            page.Id,
            page.OwnerUserId,
            page.Name,
            page.Handle,
            page.Category,
            page.Bio,
            Description = page.Bio,
            page.AvatarUrl,
            page.CoverPhotoUrl,
            CoverUrl = page.CoverPhotoUrl,
            page.WebsiteUrl,
            page.Location,
            page.IsVerified,
            FollowersCount = Math.Max(page.FollowersCount, followersCount),
            page.LikesCount,
            page.PostsCount,
            ViewsCount = totalViews,
            AdminsCount = Math.Max(1, adminsCount),
            IsFollowing = isFollowing,
            IsAdmin = isAdmin,
            page.CreatedAt,
            Posts = posts
        });
    }

    [HttpPost]
    [Authorize]
    public async Task<IActionResult> CreatePage([FromBody] CreateSocialPageRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Name))
            return BadRequest(new { message = "Page name is required." });

        var userId = RequireUserId();
        var rawHandle = string.IsNullOrWhiteSpace(request.Handle)
            ? request.Name.Trim().ToLowerInvariant().Replace(" ", "")
            : request.Handle.Trim().TrimStart('@').ToLowerInvariant().Replace(" ", "");
        if (string.IsNullOrWhiteSpace(rawHandle)) rawHandle = "page";
        var handle = $"@{rawHandle}";

        if (await dbContext.SocialPages.AnyAsync(p => p.Handle.ToLower() == handle.ToLower(), ct))
        {
            handle = $"@{rawHandle}_{Guid.NewGuid().ToString("N")[..4]}";
        }

        var page = new SocialPage
        {
            Id = Guid.NewGuid(),
            OwnerUserId = userId,
            Name = request.Name.Trim(),
            Handle = handle,
            Category = string.IsNullOrWhiteSpace(request.Category) ? "Business" : request.Category.Trim(),
            Bio = (request.Description ?? request.Bio)?.Trim(),
            AvatarUrl = request.AvatarUrl,
            CoverPhotoUrl = request.CoverUrl ?? request.CoverPhotoUrl,
            WebsiteUrl = request.WebsiteUrl?.Trim(),
            Location = request.Location?.Trim(),
            IsVerified = false,
            FollowersCount = 0,
            LikesCount = 0,
            PostsCount = 0,
            CreatedAt = DateTimeOffset.UtcNow
        };

        var ownerAdmin = new SocialPageAdmin
        {
            Id = Guid.NewGuid(),
            PageId = page.Id,
            UserId = userId,
            Role = "Owner",
            AssignedAt = DateTimeOffset.UtcNow
        };

        dbContext.SocialPages.Add(page);
        dbContext.SocialPageAdmins.Add(ownerAdmin);
        await dbContext.SaveChangesAsync(ct);

        return CreatedAtAction(nameof(GetPageById), new { id = page.Id }, ToPageDto(page, 0, false, true));
    }

    [HttpPut("{id:guid}")]
    [Authorize]
    public async Task<IActionResult> UpdatePage(Guid id, [FromBody] UpdateSocialPageRequest request, CancellationToken ct = default)
    {
        var userId = RequireUserId();
        var page = await dbContext.SocialPages.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (page is null) return NotFound(new { message = "Page not found." });

        if (!await IsPageAdminOrOwnerAsync(page, userId, ct))
            return Forbid();

        if (!string.IsNullOrWhiteSpace(request.Name)) page.Name = request.Name.Trim();
        if (!string.IsNullOrWhiteSpace(request.Category)) page.Category = request.Category.Trim();
        if (request.Description != null || request.Bio != null)
            page.Bio = (request.Description ?? request.Bio)!.Trim();
        if (request.AvatarUrl != null) page.AvatarUrl = request.AvatarUrl;
        if (request.CoverUrl != null || request.CoverPhotoUrl != null)
            page.CoverPhotoUrl = request.CoverUrl ?? request.CoverPhotoUrl;
        if (request.WebsiteUrl != null) page.WebsiteUrl = request.WebsiteUrl.Trim();
        if (request.Location != null) page.Location = request.Location.Trim();

        await dbContext.SaveChangesAsync(ct);

        var totalViews = await dbContext.CreatorAnalytics
            .AsNoTracking()
            .Where(a => a.ChannelId == id)
            .SumAsync(a => (long?)a.ViewsCount, ct) ?? 0;

        return Ok(ToPageDto(page, totalViews, false, true));
    }

    [HttpDelete("{id:guid}")]
    [Authorize]
    public async Task<IActionResult> DeletePage(Guid id, CancellationToken ct = default)
    {
        var userId = RequireUserId();
        var page = await dbContext.SocialPages.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (page is null) return NotFound(new { message = "Page not found." });

        if (!await IsPageOwnerAsync(page, userId, ct))
            return Forbid();

        dbContext.SocialPages.Remove(page);
        await dbContext.SaveChangesAsync(ct);

        return NoContent();
    }

    [HttpPost("{id:guid}/follow")]
    [Authorize]
    public async Task<IActionResult> ToggleFollow(Guid id, CancellationToken ct = default)
    {
        var userId = RequireUserId();
        var page = await dbContext.SocialPages.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (page is null) return NotFound(new { message = "Page not found." });

        var existing = await dbContext.SocialPageFollowers
            .FirstOrDefaultAsync(f => f.PageId == id && f.UserId == userId, ct);

        bool isFollowing;
        if (existing != null)
        {
            dbContext.SocialPageFollowers.Remove(existing);
            page.FollowersCount = Math.Max(0, page.FollowersCount - 1);
            isFollowing = false;
        }
        else
        {
            dbContext.SocialPageFollowers.Add(new SocialPageFollower
            {
                Id = Guid.NewGuid(),
                PageId = id,
                UserId = userId,
                IsLiked = true,
                FollowedAt = DateTimeOffset.UtcNow
            });
            page.FollowersCount++;
            isFollowing = true;
        }

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { id, isFollowing, followersCount = page.FollowersCount });
    }

    [HttpGet("{id:guid}/posts")]
    [AllowAnonymous]
    public async Task<IActionResult> GetPagePosts(Guid id, CancellationToken ct = default)
    {
        var pageExists = await dbContext.SocialPages.AnyAsync(p => p.Id == id, ct);
        if (!pageExists) return NotFound(new { message = "Page not found." });

        var posts = await dbContext.SocialPagePosts
            .AsNoTracking()
            .Include(p => p.AuthorUser)
            .Where(p => p.PageId == id)
            .OrderByDescending(p => p.CreatedAt)
            .Take(100)
            .Select(p => new
            {
                p.Id,
                p.PageId,
                p.AuthorUserId,
                AuthorName = p.AuthorUser != null ? p.AuthorUser.DisplayName : "Page Admin",
                AuthorAvatar = p.AuthorUser != null ? p.AuthorUser.AvatarUrl : null,
                p.Content,
                p.MediaUrl,
                p.PostType,
                p.LikesCount,
                p.CommentsCount,
                p.SharesCount,
                p.CreatedAt
            })
            .ToListAsync(ct);

        return Ok(posts);
    }

    [HttpPost("{id:guid}/posts")]
    [Authorize]
    public async Task<IActionResult> CreatePagePost(Guid id, [FromBody] CreatePagePostRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Content) && string.IsNullOrWhiteSpace(request.MediaUrl))
            return BadRequest(new { message = "Post content or media is required." });

        var userId = RequireUserId();
        var page = await dbContext.SocialPages.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (page is null) return NotFound(new { message = "Page not found." });

        if (!await IsPageAdminOrOwnerAsync(page, userId, ct))
            return Forbid();

        var author = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);

        var post = new SocialPagePost
        {
            Id = Guid.NewGuid(),
            PageId = id,
            AuthorUserId = userId,
            Content = request.Content?.Trim() ?? string.Empty,
            MediaUrl = request.MediaUrl,
            PostType = string.IsNullOrWhiteSpace(request.PostType) ? "Text" : request.PostType.Trim(),
            LikesCount = 0,
            CommentsCount = 0,
            SharesCount = 0,
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.SocialPagePosts.Add(post);
        page.PostsCount++;
        await dbContext.SaveChangesAsync(ct);

        return Ok(new
        {
            post.Id,
            post.PageId,
            post.AuthorUserId,
            AuthorName = author?.DisplayName ?? page.Name,
            AuthorAvatar = author?.AvatarUrl ?? page.AvatarUrl,
            post.Content,
            post.MediaUrl,
            post.PostType,
            post.LikesCount,
            post.CommentsCount,
            post.SharesCount,
            post.CreatedAt
        });
    }

    [HttpDelete("{id:guid}/posts/{postId:guid}")]
    [Authorize]
    public async Task<IActionResult> DeletePagePost(Guid id, Guid postId, CancellationToken ct = default)
    {
        var userId = RequireUserId();
        var page = await dbContext.SocialPages.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (page is null) return NotFound(new { message = "Page not found." });

        if (!await IsPageAdminOrOwnerAsync(page, userId, ct))
            return Forbid();

        var post = await dbContext.SocialPagePosts.FirstOrDefaultAsync(p => p.Id == postId && p.PageId == id, ct);
        if (post is null) return NotFound(new { message = "Page post not found." });

        dbContext.SocialPagePosts.Remove(post);
        page.PostsCount = Math.Max(0, page.PostsCount - 1);
        await dbContext.SaveChangesAsync(ct);

        return NoContent();
    }

    [HttpGet("{id:guid}/insights")]
    [Authorize]
    public async Task<IActionResult> GetPageInsights(Guid id, CancellationToken ct = default)
    {
        var userId = RequireUserId();
        var page = await dbContext.SocialPages.AsNoTracking().FirstOrDefaultAsync(p => p.Id == id, ct);
        if (page is null) return NotFound(new { message = "Page not found." });

        if (!await IsPageAdminOrOwnerAsync(page, userId, ct))
            return Forbid();

        var viewsCount = await dbContext.CreatorAnalytics
            .AsNoTracking()
            .Where(a => a.ChannelId == id)
            .SumAsync(a => (long?)a.ViewsCount, ct) ?? 0;

        var followersCount = await dbContext.SocialPageFollowers
            .CountAsync(f => f.PageId == id, ct);

        var postsCount = await dbContext.SocialPagePosts
            .CountAsync(p => p.PageId == id, ct);

        var engagement = await dbContext.SocialPagePosts
            .AsNoTracking()
            .Where(p => p.PageId == id)
            .GroupBy(_ => 1)
            .Select(g => new
            {
                Likes = g.Sum(p => p.LikesCount),
                Comments = g.Sum(p => p.CommentsCount),
                Shares = g.Sum(p => p.SharesCount)
            })
            .FirstOrDefaultAsync(ct);

        var totalLikes = engagement?.Likes ?? 0;
        var totalComments = engagement?.Comments ?? 0;
        var totalShares = engagement?.Shares ?? 0;
        var postReactions = totalLikes + totalComments + totalShares;

        return Ok(new
        {
            pageId = id,
            viewsCount,
            followersCount = Math.Max(page.FollowersCount, followersCount),
            postsCount,
            postReactions,
            likesCount = totalLikes,
            commentsCount = totalComments,
            sharesCount = totalShares
        });
    }

    [HttpGet("{id:guid}/admins")]
    [Authorize]
    public async Task<IActionResult> GetPageAdmins(Guid id, CancellationToken ct = default)
    {
        var pageExists = await dbContext.SocialPages.AnyAsync(p => p.Id == id, ct);
        if (!pageExists) return NotFound(new { message = "Page not found." });

        var admins = await dbContext.SocialPageAdmins
            .AsNoTracking()
            .Include(a => a.User)
            .Where(a => a.PageId == id)
            .OrderBy(a => a.AssignedAt)
            .Select(a => new
            {
                a.Id,
                a.PageId,
                a.UserId,
                DisplayName = a.User != null ? a.User.DisplayName : "Admin",
                AvatarUrl = a.User != null ? a.User.AvatarUrl : null,
                a.Role,
                a.AssignedAt
            })
            .ToListAsync(ct);

        return Ok(admins);
    }

    [HttpPost("{id:guid}/admins")]
    [Authorize]
    public async Task<IActionResult> AddPageAdmin(Guid id, [FromBody] AssignPageAdminRequest request, CancellationToken ct = default)
    {
        if (request.UserId == Guid.Empty)
            return BadRequest(new { message = "Valid userId is required." });

        var callerId = RequireUserId();
        var page = await dbContext.SocialPages.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (page is null) return NotFound(new { message = "Page not found." });

        if (!await IsPageOwnerAsync(page, callerId, ct))
            return Forbid();

        var targetUser = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == request.UserId, ct);
        if (targetUser is null) return NotFound(new { message = "Target user not found." });

        var role = NormalizeAdminRole(request.Role);
        var existing = await dbContext.SocialPageAdmins
            .FirstOrDefaultAsync(a => a.PageId == id && a.UserId == request.UserId, ct);

        if (existing != null)
        {
            if (existing.PageId == id && page.OwnerUserId == request.UserId && role != "Owner")
                return BadRequest(new { message = "Cannot demote the primary page owner." });

            existing.Role = role;
        }
        else
        {
            existing = new SocialPageAdmin
            {
                Id = Guid.NewGuid(),
                PageId = id,
                UserId = request.UserId,
                Role = role,
                AssignedAt = DateTimeOffset.UtcNow
            };
            dbContext.SocialPageAdmins.Add(existing);
        }

        await dbContext.SaveChangesAsync(ct);

        return Ok(new
        {
            existing.Id,
            existing.PageId,
            existing.UserId,
            DisplayName = targetUser.DisplayName,
            AvatarUrl = targetUser.AvatarUrl,
            existing.Role,
            existing.AssignedAt
        });
    }

    [HttpDelete("{id:guid}/admins/{userId:guid}")]
    [Authorize]
    public async Task<IActionResult> RemovePageAdmin(Guid id, Guid userId, CancellationToken ct = default)
    {
        var callerId = RequireUserId();
        var page = await dbContext.SocialPages.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (page is null) return NotFound(new { message = "Page not found." });

        if (!await IsPageOwnerAsync(page, callerId, ct))
            return Forbid();

        if (page.OwnerUserId == userId)
            return BadRequest(new { message = "Cannot remove the primary page owner." });

        var admin = await dbContext.SocialPageAdmins
            .FirstOrDefaultAsync(a => a.PageId == id && a.UserId == userId, ct);
        if (admin is null) return NotFound(new { message = "Page admin not found." });

        dbContext.SocialPageAdmins.Remove(admin);
        await dbContext.SaveChangesAsync(ct);

        return NoContent();
    }

    private async Task<bool> IsPageOwnerAsync(SocialPage page, Guid userId, CancellationToken ct)
    {
        if (page.OwnerUserId == userId) return true;
        return await dbContext.SocialPageAdmins.AnyAsync(
            a => a.PageId == page.Id && a.UserId == userId && a.Role == "Owner", ct);
    }

    private async Task<bool> IsPageAdminOrOwnerAsync(SocialPage page, Guid userId, CancellationToken ct)
    {
        if (page.OwnerUserId == userId) return true;
        return await dbContext.SocialPageAdmins.AnyAsync(
            a => a.PageId == page.Id && a.UserId == userId && (a.Role == "Owner" || a.Role == "Admin" || a.Role == "Editor"), ct);
    }

    private static string NormalizeAdminRole(string? role) =>
        (role ?? "Admin").Trim().ToLowerInvariant() switch
        {
            "owner" => "Owner",
            "editor" => "Editor",
            "moderator" => "Moderator",
            _ => "Admin"
        };

    private static object ToPageDto(SocialPage p, long viewsCount, bool isFollowing, bool isAdmin) => new
    {
        p.Id,
        p.OwnerUserId,
        p.Name,
        p.Handle,
        p.Category,
        p.Bio,
        Description = p.Bio,
        p.AvatarUrl,
        p.CoverPhotoUrl,
        CoverUrl = p.CoverPhotoUrl,
        p.WebsiteUrl,
        p.Location,
        p.IsVerified,
        p.FollowersCount,
        p.LikesCount,
        p.PostsCount,
        ViewsCount = viewsCount,
        IsFollowing = isFollowing,
        IsAdmin = isAdmin,
        p.CreatedAt
    };
}

public sealed record CreateSocialPageRequest(
    string Name,
    string? Handle = null,
    string? Category = "Business",
    string? Description = null,
    string? Bio = null,
    string? AvatarUrl = null,
    string? CoverUrl = null,
    string? CoverPhotoUrl = null,
    string? WebsiteUrl = null,
    string? Location = null
);

public sealed record UpdateSocialPageRequest(
    string? Name = null,
    string? Category = null,
    string? Description = null,
    string? Bio = null,
    string? AvatarUrl = null,
    string? CoverUrl = null,
    string? CoverPhotoUrl = null,
    string? WebsiteUrl = null,
    string? Location = null
);

public sealed record CreatePagePostRequest(
    string? Content,
    string? MediaUrl = null,
    string? PostType = "Text"
);

public sealed record AssignPageAdminRequest(Guid UserId, string? Role = "Admin");
