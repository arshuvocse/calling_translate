using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class NotificationsController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetNotifications(
        [FromQuery] string category = "All",
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 30,
        CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var query = dbContext.Notifications
            .AsNoTracking()
            .Where(n => n.UserId == currentUserId);

        if (!category.Equals("All", StringComparison.OrdinalIgnoreCase))
        {
            query = query.Where(n => n.Category.ToLower() == category.ToLower());
        }

        var notifications = await query
            .Include(n => n.ActorUser)
            .OrderByDescending(n => n.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(n => new NotificationDto(
                n.Id,
                n.UserId,
                n.ActorUserId,
                n.ActorUser != null ? n.ActorUser.DisplayName : null,
                n.ActorUser != null ? (n.ActorUser.AvatarUrl ?? "https://i.pravatar.cc/150?img=3") : null,
                n.Type,
                n.Category,
                n.Title,
                n.Body,
                n.TargetType,
                n.TargetId,
                n.DeepLinkUrl,
                n.IsRead,
                n.CreatedAt
            ))
            .ToListAsync(ct);

        var unreadCount = await dbContext.Notifications.CountAsync(n => n.UserId == currentUserId && !n.IsRead, ct);

        return Ok(new { notifications, unreadCount });
    }

    [HttpPost("{id:guid}/read")]
    public async Task<IActionResult> MarkAsRead(Guid id, CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var notif = await dbContext.Notifications.FirstOrDefaultAsync(n => n.Id == id && n.UserId == currentUserId, ct);
        if (notif == null) return NotFound();

        notif.IsRead = true;
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { notif.Id, notif.IsRead });
    }

    [HttpPost("read-all")]
    public async Task<IActionResult> MarkAllAsRead(CancellationToken ct = default)
    {
        var currentUserId = GetUserId();
        var unread = await dbContext.Notifications.Where(n => n.UserId == currentUserId && !n.IsRead).ToListAsync(ct);
        foreach (var item in unread) item.IsRead = true;
        await dbContext.SaveChangesAsync(ct);
        return Ok(new { updatedCount = unread.Count });
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}
