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
public sealed class GroupsController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<GroupDto>>> GetMyGroups(CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var groups = await dbContext.ChatGroups
            .AsNoTracking()
            .Where(g => g.Members.Any(m => m.UserId == currentUserId))
            .OrderByDescending(g => g.CreatedAt)
            .Select(g => new GroupDto(
                g.Id,
                g.Name,
                g.Description,
                g.AvatarUrl,
                g.InviteCode,
                g.CreatedByUserId,
                g.IsPublic,
                g.Members.Count,
                g.CreatedAt
            ))
            .ToListAsync(cancellationToken);

        return Ok(groups);
    }

    [HttpGet("discover")]
    [AllowAnonymous]
    public async Task<IActionResult> DiscoverPublicGroups([FromQuery] string? search = null, CancellationToken cancellationToken = default)
    {
        var currentUserId = GetUserId();

        var query = dbContext.ChatGroups
            .AsNoTracking()
            .Where(g => g.IsPublic);

        if (!string.IsNullOrWhiteSpace(search))
        {
            var q = search.Trim().ToLowerInvariant();
            query = query.Where(g =>
                g.Name.ToLower().Contains(q) ||
                (g.Description != null && g.Description.ToLower().Contains(q)));
        }

        var groups = await query
            .OrderByDescending(g => g.Members.Count)
            .ThenByDescending(g => g.CreatedAt)
            .Take(50)
            .Select(g => new
            {
                g.Id,
                g.Name,
                g.Description,
                g.AvatarUrl,
                g.InviteCode,
                g.CreatedByUserId,
                g.IsPublic,
                MembersCount = g.Members.Count,
                IsMember = currentUserId != Guid.Empty && g.Members.Any(m => m.UserId == currentUserId),
                g.CreatedAt
            })
            .ToListAsync(cancellationToken);

        return Ok(groups);
    }

    [HttpPost]
    public async Task<ActionResult<GroupDto>> CreateGroup([FromBody] CreateGroupRequest request, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(request.Name))
            return BadRequest("Group name is required.");

        var currentUserId = GetUserId();
        var inviteCode = $"GRP-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";

        var group = new ChatGroup
        {
            Name = request.Name.Trim(),
            Description = request.Description?.Trim(),
            AvatarUrl = request.AvatarUrl ?? "https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=300&q=80",
            InviteCode = inviteCode,
            CreatedByUserId = currentUserId,
            IsPublic = request.IsPublic,
            CreatedAt = DateTimeOffset.UtcNow
        };

        // Owner member
        group.Members.Add(new ChatGroupMember
        {
            UserId = currentUserId,
            Role = "Owner",
            JoinedAt = DateTimeOffset.UtcNow
        });

        // Add initial members if provided
        if (request.InitialMemberIds != null)
        {
            foreach (var memberId in request.InitialMemberIds.Distinct().Where(id => id != currentUserId))
            {
                var userExists = await dbContext.Users.AnyAsync(u => u.Id == memberId, cancellationToken);
                if (userExists)
                {
                    group.Members.Add(new ChatGroupMember
                    {
                        UserId = memberId,
                        Role = "Member",
                        JoinedAt = DateTimeOffset.UtcNow
                    });
                }
            }
        }

        dbContext.ChatGroups.Add(group);
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new GroupDto(
            group.Id,
            group.Name,
            group.Description,
            group.AvatarUrl,
            group.InviteCode,
            group.CreatedByUserId,
            group.IsPublic,
            group.Members.Count,
            group.CreatedAt
        ));
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetGroupDetails(Guid id, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var group = await dbContext.ChatGroups
            .AsNoTracking()
            .Include(g => g.Members)
                .ThenInclude(m => m.User)
            .FirstOrDefaultAsync(g => g.Id == id, cancellationToken);

        if (group is null) return NotFound("Group not found.");

        var isMember = group.Members.Any(m => m.UserId == currentUserId);
        if (!isMember && !group.IsPublic)
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "You are not a member of this private group." });

        var memberDtos = group.Members.Select(m => new GroupMemberDto(
            m.UserId,
            m.User?.DisplayName ?? "Member",
            m.User?.AvatarUrl,
            m.Role,
            m.IsMuted,
            m.JoinedAt
        )).ToList();

        return Ok(new
        {
            group.Id,
            group.Name,
            group.Description,
            group.AvatarUrl,
            group.InviteCode,
            group.CreatedByUserId,
            group.IsPublic,
            MembersCount = group.Members.Count,
            group.CreatedAt,
            Members = memberDtos
        });
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<GroupDto>> UpdateGroup(Guid id, [FromBody] UpdateGroupRequest request, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var group = await dbContext.ChatGroups
            .Include(g => g.Members)
            .FirstOrDefaultAsync(g => g.Id == id, cancellationToken);

        if (group is null) return NotFound("Group not found.");

        var caller = group.Members.FirstOrDefault(m => m.UserId == currentUserId);
        if (caller is null || (caller.Role != "Owner" && caller.Role != "Admin"))
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "Only group owners or admins can edit group settings." });

        if (!string.IsNullOrWhiteSpace(request.Name)) group.Name = request.Name.Trim();
        if (request.Description != null) group.Description = request.Description.Trim();
        if (request.IsPublic.HasValue) group.IsPublic = request.IsPublic.Value;
        if (request.AvatarUrl != null) group.AvatarUrl = request.AvatarUrl;

        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new GroupDto(
            group.Id,
            group.Name,
            group.Description,
            group.AvatarUrl,
            group.InviteCode,
            group.CreatedByUserId,
            group.IsPublic,
            group.Members.Count,
            group.CreatedAt
        ));
    }

    [HttpPost("join")]
    public async Task<ActionResult<GroupDto>> JoinGroup([FromBody] JoinGroupByCodeRequest request, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(request.InviteCode))
            return BadRequest("Invite code is required.");

        var currentUserId = GetUserId();
        var code = request.InviteCode.Trim().ToUpperInvariant();

        var group = await dbContext.ChatGroups
            .Include(g => g.Members)
            .FirstOrDefaultAsync(g => g.InviteCode == code, cancellationToken);

        if (group is null) return NotFound("Group with specified invite code was not found.");

        if (!group.Members.Any(m => m.UserId == currentUserId))
        {
            group.Members.Add(new ChatGroupMember
            {
                UserId = currentUserId,
                Role = "Member",
                JoinedAt = DateTimeOffset.UtcNow
            });

            await dbContext.SaveChangesAsync(cancellationToken);
        }

        return Ok(new GroupDto(
            group.Id,
            group.Name,
            group.Description,
            group.AvatarUrl,
            group.InviteCode,
            group.CreatedByUserId,
            group.IsPublic,
            group.Members.Count,
            group.CreatedAt
        ));
    }

    [HttpPost("{id:guid}/members")]
    public async Task<IActionResult> AddMember(Guid id, [FromBody] AddGroupMemberRequest request, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var group = await dbContext.ChatGroups
            .Include(g => g.Members)
            .FirstOrDefaultAsync(g => g.Id == id, cancellationToken);

        if (group is null) return NotFound("Group not found.");

        var callerMember = group.Members.FirstOrDefault(m => m.UserId == currentUserId);
        if (callerMember is null || (callerMember.Role != "Owner" && callerMember.Role != "Admin"))
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "Only group owners or admins can add members." });

        if (group.Members.Any(m => m.UserId == request.UserId))
            return BadRequest("User is already a member of this group.");

        var targetUserExists = await dbContext.Users.AnyAsync(u => u.Id == request.UserId, cancellationToken);
        if (!targetUserExists) return NotFound("Target user not found.");

        group.Members.Add(new ChatGroupMember
        {
            UserId = request.UserId,
            Role = request.Role,
            JoinedAt = DateTimeOffset.UtcNow
        });

        await dbContext.SaveChangesAsync(cancellationToken);
        return Ok(new { success = true, groupId = id, userId = request.UserId, role = request.Role });
    }

    [HttpDelete("{id:guid}/members/{userId:guid}")]
    public async Task<IActionResult> RemoveMember(Guid id, Guid userId, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var group = await dbContext.ChatGroups
            .Include(g => g.Members)
            .FirstOrDefaultAsync(g => g.Id == id, cancellationToken);

        if (group is null) return NotFound("Group not found.");

        var targetMember = group.Members.FirstOrDefault(m => m.UserId == userId);
        if (targetMember is null) return NotFound("Member not found in this group.");

        var callerMember = group.Members.FirstOrDefault(m => m.UserId == currentUserId);

        // Can leave oneself, or Owner/Admin can remove other members (Owner cannot be removed)
        if (currentUserId != userId)
        {
            if (callerMember is null || (callerMember.Role != "Owner" && callerMember.Role != "Admin"))
                return StatusCode(StatusCodes.Status403Forbidden, new { error = "Only owners or admins can remove other members." });

            if (targetMember.Role == "Owner")
                return StatusCode(StatusCodes.Status403Forbidden, new { error = "The group owner cannot be removed." });
        }

        group.Members.Remove(targetMember);
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new { success = true, groupId = id, userId });
    }

    [HttpPut("{id:guid}/members/{userId:guid}/role")]
    public async Task<IActionResult> UpdateMemberRole(
        Guid id,
        Guid userId,
        [FromBody] UpdateGroupMemberRoleRequest request,
        CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var group = await dbContext.ChatGroups
            .Include(g => g.Members)
            .FirstOrDefaultAsync(g => g.Id == id, cancellationToken);

        if (group is null) return NotFound("Group not found.");

        var caller = group.Members.FirstOrDefault(m => m.UserId == currentUserId);
        if (caller is null || (caller.Role != "Owner" && caller.Role != "Admin"))
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "Only group owners or admins can update member roles." });

        var target = group.Members.FirstOrDefault(m => m.UserId == userId);
        if (target is null) return NotFound("Member not found in this group.");
        if (target.Role == "Owner")
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "Cannot change the group owner's role." });

        var normalizedRole = (request.Role ?? "Member").Trim().ToLowerInvariant() switch
        {
            "admin" => "Admin",
            "moderator" => "Moderator",
            "member" => "Member",
            _ => string.Empty
        };

        if (string.IsNullOrEmpty(normalizedRole))
            return BadRequest(new { error = "Role must be Admin, Moderator, or Member." });

        target.Role = normalizedRole;
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new { success = true, groupId = id, userId, role = target.Role });
    }

    [HttpPost("{id:guid}/members/{userId:guid}/mute")]
    public async Task<IActionResult> ToggleMemberMute(
        Guid id,
        Guid userId,
        [FromBody] MuteGroupMemberRequest? request = null,
        CancellationToken cancellationToken = default)
    {
        var currentUserId = GetUserId();

        var group = await dbContext.ChatGroups
            .Include(g => g.Members)
            .FirstOrDefaultAsync(g => g.Id == id, cancellationToken);

        if (group is null) return NotFound("Group not found.");

        var caller = group.Members.FirstOrDefault(m => m.UserId == currentUserId);
        if (caller is null || (caller.Role != "Owner" && caller.Role != "Admin"))
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "Only group owners or admins can mute members." });

        var target = group.Members.FirstOrDefault(m => m.UserId == userId);
        if (target is null) return NotFound("Member not found in this group.");
        if (target.Role == "Owner")
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "Cannot mute the group owner." });

        target.IsMuted = request?.IsMuted ?? !target.IsMuted;
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new { success = true, groupId = id, userId, isMuted = target.IsMuted });
    }

    [HttpGet("{id:guid}/messages")]
    public async Task<IActionResult> GetGroupMessages(Guid id, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var isMember = await dbContext.ChatGroupMembers
            .AnyAsync(m => m.GroupId == id && m.UserId == currentUserId, cancellationToken);

        if (!isMember)
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "You are not a member of this group." });

        var messages = await dbContext.ChatMessages
            .AsNoTracking()
            .Where(m => m.GroupId == id && !m.IsDeleted)
            .OrderBy(m => m.CreatedAt)
            .Take(100)
            .Select(m => new ChatMessageExtendedResponse(
                m.Id,
                m.SenderUserId,
                m.RecipientUserId,
                m.GroupId,
                m.Message,
                m.MessageType,
                m.MediaUrl,
                m.ClientMessageId,
                m.DeliveryStatus,
                m.DeliveredAt,
                m.ReadAt,
                m.ReplyToMessageId,
                m.IsEdited,
                m.EditedAt,
                m.IsDeleted,
                m.VoiceDurationSeconds,
                m.FileName,
                m.FileSize,
                m.SourceLanguage,
                m.TargetLanguage,
                m.TranslatedMessage,
                m.CreatedAt
            ))
            .ToListAsync(cancellationToken);

        return Ok(messages);
    }

    [HttpGet("{id:guid}/posts")]
    public async Task<IActionResult> GetGroupPosts(Guid id, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var group = await dbContext.ChatGroups
            .AsNoTracking()
            .FirstOrDefaultAsync(g => g.Id == id, cancellationToken);

        if (group is null) return NotFound("Group not found.");

        var isMember = await dbContext.ChatGroupMembers
            .AnyAsync(m => m.GroupId == id && m.UserId == currentUserId, cancellationToken);

        if (!isMember && !group.IsPublic)
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "You are not a member of this private group." });

        var posts = await dbContext.GroupPosts
            .AsNoTracking()
            .Include(p => p.AuthorUser)
            .Where(p => p.GroupId == id)
            .OrderByDescending(p => p.IsPinned)
            .ThenByDescending(p => p.CreatedAt)
            .Take(100)
            .Select(p => new
            {
                p.Id,
                p.GroupId,
                p.AuthorUserId,
                AuthorName = p.AuthorUser != null ? p.AuthorUser.DisplayName : "Member",
                AuthorAvatar = p.AuthorUser != null ? p.AuthorUser.AvatarUrl : null,
                p.Content,
                p.MediaUrl,
                p.PostType,
                p.LikesCount,
                p.CommentsCount,
                p.IsPinned,
                p.CreatedAt,
                p.UpdatedAt
            })
            .ToListAsync(cancellationToken);

        return Ok(posts);
    }

    [HttpPost("{id:guid}/posts")]
    public async Task<IActionResult> CreateGroupPost(Guid id, [FromBody] CreateGroupPostRequest request, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(request.Content) && string.IsNullOrWhiteSpace(request.MediaUrl))
            return BadRequest(new { error = "Post content or media URL is required." });

        var currentUserId = GetUserId();

        var groupExists = await dbContext.ChatGroups.AnyAsync(g => g.Id == id, cancellationToken);
        if (!groupExists) return NotFound("Group not found.");

        var membership = await dbContext.ChatGroupMembers
            .FirstOrDefaultAsync(m => m.GroupId == id && m.UserId == currentUserId, cancellationToken);

        if (membership is null)
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "You must be a member of this group to post." });

        if (membership.IsMuted)
            return StatusCode(StatusCodes.Status403Forbidden, new { error = "You are muted in this group." });

        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == currentUserId, cancellationToken);

        var post = new GroupPost
        {
            Id = Guid.NewGuid(),
            GroupId = id,
            AuthorUserId = currentUserId,
            Content = request.Content?.Trim() ?? string.Empty,
            MediaUrl = request.MediaUrl,
            PostType = string.IsNullOrWhiteSpace(request.PostType) ? "Text" : request.PostType.Trim(),
            IsPinned = request.IsPinned && (membership.Role == "Owner" || membership.Role == "Admin"),
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.GroupPosts.Add(post);
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new
        {
            post.Id,
            post.GroupId,
            post.AuthorUserId,
            AuthorName = user?.DisplayName ?? "Member",
            AuthorAvatar = user?.AvatarUrl,
            post.Content,
            post.MediaUrl,
            post.PostType,
            post.LikesCount,
            post.CommentsCount,
            post.IsPinned,
            post.CreatedAt,
            post.UpdatedAt
        });
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

public sealed record UpdateGroupRequest(string? Name = null, string? Description = null, bool? IsPublic = null, string? AvatarUrl = null);
public sealed record UpdateGroupMemberRoleRequest(string Role);
public sealed record MuteGroupMemberRequest(bool? IsMuted = null);
public sealed record CreateGroupPostRequest(string? Content, string? MediaUrl = null, string? PostType = "Text", bool IsPinned = false);
