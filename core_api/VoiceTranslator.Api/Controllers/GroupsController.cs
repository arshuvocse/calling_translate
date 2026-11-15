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
            return Forbid("You are not a member of this private group.");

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
            return Forbid("Only group owners or admins can add members.");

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
                return Forbid("Only owners or admins can remove other members.");

            if (targetMember.Role == "Owner")
                return Forbid("The group owner cannot be removed.");
        }

        group.Members.Remove(targetMember);
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new { success = true, groupId = id, userId });
    }

    [HttpGet("{id:guid}/messages")]
    public async Task<IActionResult> GetGroupMessages(Guid id, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();

        var isMember = await dbContext.ChatGroupMembers
            .AnyAsync(m => m.GroupId == id && m.UserId == currentUserId, cancellationToken);

        if (!isMember)
            return Forbid("You are not a member of this group.");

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

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}
