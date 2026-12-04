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
[Route("api/rooms")]
[Authorize]
public sealed class RoomsController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<RoomDto>>> GetRooms(CancellationToken cancellationToken)
    {
        var rooms = await dbContext.Rooms
            .Include(x => x.Participants)
            .OrderByDescending(x => x.CreatedAt)
            .Select(x => new RoomDto(
                x.Id,
                x.Name,
                x.RoomType,
                x.Participants.Count(p => p.LeftAt == null),
                x.Status,
                x.CreatedAt))
            .ToListAsync(cancellationToken);

        return Ok(rooms);
    }

    [HttpPost]
    public async Task<ActionResult<RoomDto>> CreateRoom(CreateRoomRequest request, CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var meetingCode = $"MTG-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";

        var room = new Room
        {
            Name = request.Name.Trim(),
            RoomType = request.RoomType.Trim(),
            CreatedByUserId = userId,
            Status = "Active",
            MeetingCode = meetingCode,
            MaxParticipants = 50
        };

        room.Participants.Add(new RoomParticipant
        {
            UserId = userId,
            IsSpeaking = true,
            Role = "Host",
            IsVideoEnabled = request.RoomType.Equals("Video", StringComparison.OrdinalIgnoreCase)
        });

        dbContext.Rooms.Add(room);
        await dbContext.SaveChangesAsync(cancellationToken);

        return Ok(new RoomDto(room.Id, room.Name, room.RoomType, 1, room.Status, room.CreatedAt));
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetRoomDetails(Guid id, CancellationToken cancellationToken)
    {
        var room = await dbContext.Rooms
            .AsNoTracking()
            .Include(r => r.Participants)
                .ThenInclude(p => p.User)
            .FirstOrDefaultAsync(r => r.Id == id, cancellationToken);

        if (room is null) return NotFound("Room not found.");

        var participantList = room.Participants
            .Where(p => p.LeftAt is null)
            .Select(p => new
            {
                p.UserId,
                DisplayName = p.User?.DisplayName ?? "Participant",
                p.User?.AvatarUrl,
                p.Role,
                p.IsMuted,
                p.IsSpeaking,
                p.IsHandRaised,
                p.IsVideoEnabled,
                p.JoinedAt
            })
            .ToList();

        return Ok(new
        {
            room.Id,
            room.Name,
            room.RoomType,
            room.Status,
            room.MeetingCode,
            room.CreatedByUserId,
            room.IsScreenSharing,
            room.ScreenSharerUserId,
            room.MaxParticipants,
            room.CreatedAt,
            ActiveParticipantsCount = participantList.Count,
            Participants = participantList
        });
    }

    [HttpPost("{id:guid}/action")]
    public async Task<IActionResult> RoomAction(Guid id, [FromBody] RoomActionRequest request, CancellationToken cancellationToken)
    {
        var currentUserId = GetUserId();
        var room = await dbContext.Rooms
            .Include(r => r.Participants)
            .FirstOrDefaultAsync(r => r.Id == id, cancellationToken);

        if (room is null) return NotFound("Room not found.");

        var callerParticipant = room.Participants.FirstOrDefault(p => p.UserId == currentUserId && p.LeftAt is null);
        var isHost = room.CreatedByUserId == currentUserId || callerParticipant?.Role == "Host" || callerParticipant?.Role == "CoHost";

        switch (request.Action.ToLowerInvariant())
        {
            case "mute":
            {
                var targetId = request.TargetUserId ?? currentUserId;
                if (targetId != currentUserId && !isHost)
                    return StatusCode(StatusCodes.Status403Forbidden, new { error = "Only hosts can mute other participants." });

                var target = room.Participants.FirstOrDefault(p => p.UserId == targetId && p.LeftAt is null);
                if (target is not null) target.IsMuted = true;
                break;
            }
            case "unmute":
            {
                var targetId = request.TargetUserId ?? currentUserId;
                var target = room.Participants.FirstOrDefault(p => p.UserId == targetId && p.LeftAt is null);
                if (target is not null) target.IsMuted = false;
                break;
            }
            case "raise-hand":
            {
                if (callerParticipant is not null) callerParticipant.IsHandRaised = true;
                break;
            }
            case "lower-hand":
            {
                var targetId = request.TargetUserId ?? currentUserId;
                if (targetId != currentUserId && !isHost)
                    return StatusCode(StatusCodes.Status403Forbidden, new { error = "Only hosts can lower another participant's hand." });

                var target = room.Participants.FirstOrDefault(p => p.UserId == targetId && p.LeftAt is null);
                if (target is not null) target.IsHandRaised = false;
                break;
            }
            case "kick":
            {
                if (!isHost) return StatusCode(StatusCodes.Status403Forbidden, new { error = "Only hosts can remove participants." });
                if (!request.TargetUserId.HasValue) return BadRequest("TargetUserId is required for kick.");

                var target = room.Participants.FirstOrDefault(p => p.UserId == request.TargetUserId.Value && p.LeftAt is null);
                if (target is not null) target.LeftAt = DateTimeOffset.UtcNow;
                break;
            }
            case "toggle-screen-share":
            {
                if (room.IsScreenSharing && room.ScreenSharerUserId == currentUserId)
                {
                    room.IsScreenSharing = false;
                    room.ScreenSharerUserId = null;
                }
                else
                {
                    room.IsScreenSharing = true;
                    room.ScreenSharerUserId = currentUserId;
                }
                break;
            }
            default:
                return BadRequest($"Unsupported room action: {request.Action}");
        }

        await dbContext.SaveChangesAsync(cancellationToken);
        return Ok(new
        {
            action = request.Action,
            roomId = id,
            isScreenSharing = room.IsScreenSharing,
            screenSharerUserId = room.ScreenSharerUserId
        });
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}
