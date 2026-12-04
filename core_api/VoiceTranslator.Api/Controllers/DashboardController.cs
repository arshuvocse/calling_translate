using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/dashboard")]
[Authorize]
public sealed class DashboardController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet("galaxy")]
    [HttpGet("summary")]
    public async Task<ActionResult<DashboardSummaryDto>> GetGalaxySummary(CancellationToken cancellationToken)
    {
        var onlineCutoff = DateTimeOffset.UtcNow.AddMinutes(-15);

        var users = await dbContext.Users
            .AsNoTracking()
            .Where(x => !x.IsDeactivated)
            .OrderByDescending(x => x.LastLoginAt ?? x.CreatedAt)
            .Take(10)
            .Select(x => new ActiveUserDto(
                x.Id,
                x.DisplayName,
                x.PreferredSourceLanguage,
                x.PreferredTargetLanguage,
                x.LastLoginAt != null && x.LastLoginAt > onlineCutoff))
            .ToListAsync(cancellationToken);

        var totalActiveUsersCount = await dbContext.Users
            .CountAsync(x => !x.IsDeactivated && x.LastLoginAt != null && x.LastLoginAt > onlineCutoff, cancellationToken);
        var activeRoomsCount = await dbContext.Rooms.CountAsync(x => x.Status == "Active", cancellationToken);
        var totalSpacesCount = await dbContext.Spaces.CountAsync(cancellationToken);

        var summary = new DashboardSummaryDto(
            totalActiveUsersCount,
            activeRoomsCount,
            totalSpacesCount,
            users);

        return Ok(summary);
    }
}
