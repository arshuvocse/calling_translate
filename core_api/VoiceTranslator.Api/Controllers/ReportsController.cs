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
public sealed class ReportsController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpPost]
    public async Task<IActionResult> SubmitReport([FromBody] CreateReportRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.TargetType) || string.IsNullOrWhiteSpace(request.Reason))
            return BadRequest("TargetType and Reason are required.");

        var userId = GetUserId();
        var report = new Report
        {
            ReporterUserId = userId,
            TargetType = request.TargetType.Trim(),
            TargetId = request.TargetId,
            Reason = request.Reason.Trim(),
            Details = request.Details?.Trim(),
            Status = "Pending",
            CreatedAt = DateTime.UtcNow
        };

        dbContext.Reports.Add(report);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { report.Id, report.Status, message = "Report submitted successfully for moderation review." });
    }

    [HttpGet]
    public async Task<IActionResult> GetReports([FromQuery] string? status = "Pending", CancellationToken ct = default)
    {
        var query = dbContext.Reports.AsNoTracking().AsQueryable();
        if (!string.IsNullOrWhiteSpace(status)) query = query.Where(r => r.Status.ToLower() == status.ToLower());

        var reports = await query
            .Include(r => r.ReporterUser)
            .OrderByDescending(r => r.CreatedAt)
            .Select(r => new
            {
                r.Id,
                r.ReporterUserId,
                ReporterName = r.ReporterUser != null ? r.ReporterUser.DisplayName : "Reporter",
                r.TargetType,
                r.TargetId,
                r.Reason,
                r.Details,
                r.Status,
                r.CreatedAt
            })
            .ToListAsync(ct);

        return Ok(reports);
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}
