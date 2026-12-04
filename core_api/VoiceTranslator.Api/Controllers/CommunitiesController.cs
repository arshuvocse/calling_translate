using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using System.Data;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/[controller]")]
public sealed class CommunitiesController : ControllerBase
{
    private readonly IConfiguration _configuration;
    private readonly ILogger<CommunitiesController> _logger;
    private readonly IApplicationDbContext _dbContext;
    private readonly string _connectionString;

    public CommunitiesController(
        IConfiguration configuration,
        ILogger<CommunitiesController> logger,
        IApplicationDbContext dbContext)
    {
        _configuration = configuration;
        _logger = logger;
        _dbContext = dbContext;
        _connectionString = _configuration.GetConnectionString("DefaultConnection")
                            ?? throw new InvalidOperationException("ConnectionStrings:DefaultConnection is not configured.");
    }

    private Guid GetUserId(bool required = true)
    {
        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub)
                  ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (Guid.TryParse(sub, out var parsed) && parsed != Guid.Empty) return parsed;
        if (required) throw new UnauthorizedAccessException("Authenticated user id is missing.");
        return Guid.Empty;
    }

    // ── 1. GET ALL / DISCOVER COMMUNITIES ─────────────────────────────────────
    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> GetCommunities(CancellationToken ct = default)
    {
        var userId = GetUserId(required: false);
        var list = new List<CommunitySummaryDto>();

        try
        {
            using var conn = new SqlConnection(_connectionString);
            using var cmd = new SqlCommand("dbo.sp_trans_GetDiscoverCommunities", conn)
            {
                CommandType = CommandType.StoredProcedure
            };
            cmd.Parameters.AddWithValue("@UserId", userId);

            await conn.OpenAsync(ct);
            using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                list.Add(new CommunitySummaryDto(
                    reader.GetGuid(reader.GetOrdinal("Id")),
                    reader.GetString(reader.GetOrdinal("Name")),
                    reader.IsDBNull(reader.GetOrdinal("Description")) ? null : reader.GetString(reader.GetOrdinal("Description")),
                    reader.IsDBNull(reader.GetOrdinal("CoverImageUrl")) ? null : reader.GetString(reader.GetOrdinal("CoverImageUrl")),
                    reader.IsDBNull(reader.GetOrdinal("IconUrl")) ? null : reader.GetString(reader.GetOrdinal("IconUrl")),
                    reader.GetInt32(reader.GetOrdinal("GroupLimit")),
                    reader.GetInt32(reader.GetOrdinal("CurrentGroupsCount")),
                    reader.GetInt32(reader.GetOrdinal("TotalMembersCount")),
                    reader.GetString(reader.GetOrdinal("CreatorName")),
                    reader.IsDBNull(reader.GetOrdinal("CreatorAvatar")) ? null : reader.GetString(reader.GetOrdinal("CreatorAvatar")),
                    reader.GetInt32(reader.GetOrdinal("IsMember")) == 1,
                    reader.GetDateTimeOffset(reader.GetOrdinal("CreatedAt"))
                ));
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error getting communities from database");
            return StatusCode(500, new { Message = "Failed to load communities.", Error = ex.Message });
        }

        return Ok(list);
    }

    // ── 2. CREATE COMMUNITY (Enforcing 10-15 groups) ──────────────────────────
    [HttpPost]
    public async Task<IActionResult> CreateCommunity([FromBody] CreateCommunityRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Name))
            return BadRequest(new { Message = "Community name is required." });

        int limit = request.GroupLimit;
        if (limit < 10) limit = 10;
        if (limit > 15) limit = 15;

        var userId = GetUserId();

        try
        {
            using var conn = new SqlConnection(_connectionString);
            using var cmd = new SqlCommand("dbo.sp_trans_CreateCommunity", conn)
            {
                CommandType = CommandType.StoredProcedure
            };
            cmd.Parameters.AddWithValue("@Name", request.Name.Trim());
            cmd.Parameters.AddWithValue("@Description", (object?)request.Description?.Trim() ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@CoverImageUrl", (object?)request.CoverImageUrl ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@IconUrl", (object?)request.IconUrl ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@GroupLimit", limit);
            var resolvedCreatorName = !string.IsNullOrWhiteSpace(request.CreatorName)
                ? request.CreatorName.Trim()
                : (User.FindFirstValue("displayName") ?? User.FindFirstValue(ClaimTypes.Name) ?? "Member");
            cmd.Parameters.AddWithValue("@CreatedByUserId", userId);
            cmd.Parameters.AddWithValue("@CreatorName", resolvedCreatorName);
            cmd.Parameters.AddWithValue("@CreatorAvatar", (object?)request.CreatorAvatar ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@FirstGroupName", (object?)request.FirstGroupName ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@FirstGroupDescription", (object?)request.FirstGroupDescription ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@FirstGroupIsPublic", request.FirstGroupIsPublic);

            await conn.OpenAsync(ct);
            using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                var created = new CommunitySummaryDto(
                    reader.GetGuid(reader.GetOrdinal("Id")),
                    reader.GetString(reader.GetOrdinal("Name")),
                    reader.IsDBNull(reader.GetOrdinal("Description")) ? null : reader.GetString(reader.GetOrdinal("Description")),
                    reader.IsDBNull(reader.GetOrdinal("CoverImageUrl")) ? null : reader.GetString(reader.GetOrdinal("CoverImageUrl")),
                    reader.IsDBNull(reader.GetOrdinal("IconUrl")) ? null : reader.GetString(reader.GetOrdinal("IconUrl")),
                    reader.GetInt32(reader.GetOrdinal("GroupLimit")),
                    reader.GetInt32(reader.GetOrdinal("CurrentGroupsCount")),
                    reader.GetInt32(reader.GetOrdinal("TotalMembersCount")),
                    reader.GetString(reader.GetOrdinal("CreatorName")),
                    reader.IsDBNull(reader.GetOrdinal("CreatorAvatar")) ? null : reader.GetString(reader.GetOrdinal("CreatorAvatar")),
                    true,
                    reader.GetDateTimeOffset(reader.GetOrdinal("CreatedAt"))
                );
                return Ok(created);
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error creating community");
            return StatusCode(500, new { Message = "Failed to create community.", Error = ex.Message });
        }

        return StatusCode(500, new { Message = "Failed to create community." });
    }

    // ── 3. GET COMMUNITY DETAILS ──────────────────────────────────────────────
    [HttpGet("{id:guid}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetCommunityDetails(Guid id, CancellationToken ct = default)
    {
        var userId = GetUserId(required: false);

        try
        {
            using var conn = new SqlConnection(_connectionString);
            using var cmd = new SqlCommand("dbo.sp_trans_GetCommunityDetails", conn)
            {
                CommandType = CommandType.StoredProcedure
            };
            cmd.Parameters.AddWithValue("@CommunityId", id);
            cmd.Parameters.AddWithValue("@UserId", userId);

            await conn.OpenAsync(ct);
            using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                var dto = new CommunityDetailDto(
                    reader.GetGuid(reader.GetOrdinal("Id")),
                    reader.GetString(reader.GetOrdinal("Name")),
                    reader.IsDBNull(reader.GetOrdinal("Description")) ? null : reader.GetString(reader.GetOrdinal("Description")),
                    reader.IsDBNull(reader.GetOrdinal("CoverImageUrl")) ? null : reader.GetString(reader.GetOrdinal("CoverImageUrl")),
                    reader.IsDBNull(reader.GetOrdinal("IconUrl")) ? null : reader.GetString(reader.GetOrdinal("IconUrl")),
                    reader.GetInt32(reader.GetOrdinal("GroupLimit")),
                    reader.GetInt32(reader.GetOrdinal("CurrentGroupsCount")),
                    reader.GetInt32(reader.GetOrdinal("AdminsCount")),
                    reader.GetInt32(reader.GetOrdinal("TotalMembersCount")),
                    reader.GetString(reader.GetOrdinal("CreatorName")),
                    reader.IsDBNull(reader.GetOrdinal("CreatorAvatar")) ? null : reader.GetString(reader.GetOrdinal("CreatorAvatar")),
                    reader.GetInt32(reader.GetOrdinal("IsMember")) == 1,
                    reader.GetString(reader.GetOrdinal("UserRole")),
                    reader.GetDateTimeOffset(reader.GetOrdinal("CreatedAt"))
                );
                return Ok(dto);
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error loading community details for {Id}", id);
            return StatusCode(500, new { Message = "Failed to load community details." });
        }

        return NotFound(new { Message = "Community not found." });
    }

    // ── 4. GET COMMUNITY GROUPS ───────────────────────────────────────────────
    [HttpGet("{id:guid}/groups")]
    [AllowAnonymous]
    public async Task<IActionResult> GetCommunityGroups(Guid id, CancellationToken ct = default)
    {
        var groups = new List<CommunityGroupDto>();

        try
        {
            using var conn = new SqlConnection(_connectionString);
            using var cmd = new SqlCommand("dbo.sp_trans_GetCommunityGroups", conn)
            {
                CommandType = CommandType.StoredProcedure
            };
            cmd.Parameters.AddWithValue("@CommunityId", id);

            await conn.OpenAsync(ct);
            using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                groups.Add(new CommunityGroupDto(
                    reader.GetGuid(reader.GetOrdinal("Id")),
                    reader.GetGuid(reader.GetOrdinal("CommunityId")),
                    reader.GetString(reader.GetOrdinal("GroupName")),
                    reader.IsDBNull(reader.GetOrdinal("Description")) ? null : reader.GetString(reader.GetOrdinal("Description")),
                    reader.IsDBNull(reader.GetOrdinal("IconUrl")) ? null : reader.GetString(reader.GetOrdinal("IconUrl")),
                    reader.GetBoolean(reader.GetOrdinal("IsPublic")),
                    reader.GetInt32(reader.GetOrdinal("OrderIndex")),
                    reader.GetInt32(reader.GetOrdinal("MembersCount")),
                    reader.GetDateTimeOffset(reader.GetOrdinal("CreatedAt"))
                ));
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error loading groups for community {Id}", id);
        }

        return Ok(groups);
    }

    // ── 5. ADD OR LINK GROUP TO COMMUNITY ────────────────────────────────────
    [HttpPost("{id:guid}/groups")]
    public async Task<IActionResult> AddGroupToCommunity(Guid id, [FromBody] AddCommunityGroupRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.GroupName))
            return BadRequest(new { Message = "Group name is required." });

        try
        {
            using var conn = new SqlConnection(_connectionString);
            using var cmd = new SqlCommand("dbo.sp_trans_AddGroupToCommunity", conn)
            {
                CommandType = CommandType.StoredProcedure
            };
            cmd.Parameters.AddWithValue("@CommunityId", id);
            cmd.Parameters.AddWithValue("@GroupName", request.GroupName.Trim());
            cmd.Parameters.AddWithValue("@Description", (object?)request.Description?.Trim() ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@IconUrl", (object?)request.IconUrl ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@IsPublic", request.IsPublic);

            await conn.OpenAsync(ct);
            using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                return Ok(new CommunityGroupDto(
                    reader.GetGuid(reader.GetOrdinal("Id")),
                    reader.GetGuid(reader.GetOrdinal("CommunityId")),
                    reader.GetString(reader.GetOrdinal("GroupName")),
                    reader.IsDBNull(reader.GetOrdinal("Description")) ? null : reader.GetString(reader.GetOrdinal("Description")),
                    reader.IsDBNull(reader.GetOrdinal("IconUrl")) ? null : reader.GetString(reader.GetOrdinal("IconUrl")),
                    reader.GetBoolean(reader.GetOrdinal("IsPublic")),
                    reader.GetInt32(reader.GetOrdinal("OrderIndex")),
                    reader.GetInt32(reader.GetOrdinal("MembersCount")),
                    reader.GetDateTimeOffset(reader.GetOrdinal("CreatedAt"))
                ));
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error adding group to community {Id}", id);
            return BadRequest(new { Message = ex.Message });
        }

        return StatusCode(500, new { Message = "Failed to add group to community." });
    }

    // ── 6. GET COMMUNITY MEMBERS ──────────────────────────────────────────────
    [HttpGet("{id:guid}/members")]
    [AllowAnonymous]
    public async Task<IActionResult> GetCommunityMembers(Guid id, [FromQuery] string? roleFilter = "All", CancellationToken ct = default)
    {
        var members = new List<CommunityMemberDto>();

        try
        {
            using var conn = new SqlConnection(_connectionString);
            using var cmd = new SqlCommand("dbo.sp_trans_GetCommunityMembers", conn)
            {
                CommandType = CommandType.StoredProcedure
            };
            cmd.Parameters.AddWithValue("@CommunityId", id);
            cmd.Parameters.AddWithValue("@RoleFilter", (object?)roleFilter ?? DBNull.Value);

            await conn.OpenAsync(ct);
            using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                members.Add(new CommunityMemberDto(
                    reader.GetGuid(reader.GetOrdinal("Id")),
                    reader.GetGuid(reader.GetOrdinal("CommunityId")),
                    reader.GetGuid(reader.GetOrdinal("UserId")),
                    reader.GetString(reader.GetOrdinal("DisplayName")),
                    reader.IsDBNull(reader.GetOrdinal("AvatarUrl")) ? null : reader.GetString(reader.GetOrdinal("AvatarUrl")),
                    reader.GetString(reader.GetOrdinal("Role")),
                    reader.GetBoolean(reader.GetOrdinal("IsOnline")),
                    reader.GetDateTimeOffset(reader.GetOrdinal("JoinedAt"))
                ));
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error loading members for community {Id}", id);
        }

        return Ok(members);
    }

    // ── 7. TOGGLE ADMIN ROLE ──────────────────────────────────────────────────
    [HttpPost("{id:guid}/admins/{userId:guid}")]
    public async Task<IActionResult> ToggleAdmin(Guid id, Guid userId, [FromQuery] bool makeAdmin = true, CancellationToken ct = default)
    {
        try
        {
            using var conn = new SqlConnection(_connectionString);
            using var cmd = new SqlCommand("dbo.sp_trans_ToggleCommunityAdmin", conn)
            {
                CommandType = CommandType.StoredProcedure
            };
            cmd.Parameters.AddWithValue("@CommunityId", id);
            cmd.Parameters.AddWithValue("@UserId", userId);
            cmd.Parameters.AddWithValue("@MakeAdmin", makeAdmin);

            await conn.OpenAsync(ct);
            await cmd.ExecuteNonQueryAsync(ct);
            return Ok(new { Success = true, Message = makeAdmin ? "Admin promoted." : "Admin removed." });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error toggling admin for community {Id}", id);
            return BadRequest(new { Message = ex.Message });
        }
    }

    // ── 8. GET COMMUNITY ANNOUNCEMENTS ────────────────────────────────────────
    [HttpGet("{id:guid}/announcements")]
    [AllowAnonymous]
    public async Task<IActionResult> GetCommunityAnnouncements(Guid id, CancellationToken ct = default)
    {
        var announcements = new List<CommunityAnnouncementDto>();

        try
        {
            using var conn = new SqlConnection(_connectionString);
            using var cmd = new SqlCommand("dbo.sp_trans_GetCommunityAnnouncements", conn)
            {
                CommandType = CommandType.StoredProcedure
            };
            cmd.Parameters.AddWithValue("@CommunityId", id);

            await conn.OpenAsync(ct);
            using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                announcements.Add(new CommunityAnnouncementDto(
                    reader.GetGuid(reader.GetOrdinal("Id")),
                    reader.GetGuid(reader.GetOrdinal("CommunityId")),
                    reader.GetGuid(reader.GetOrdinal("AuthorUserId")),
                    reader.GetString(reader.GetOrdinal("AuthorName")),
                    reader.IsDBNull(reader.GetOrdinal("AuthorAvatar")) ? null : reader.GetString(reader.GetOrdinal("AuthorAvatar")),
                    reader.GetString(reader.GetOrdinal("AuthorRole")),
                    reader.IsDBNull(reader.GetOrdinal("Title")) ? null : reader.GetString(reader.GetOrdinal("Title")),
                    reader.GetString(reader.GetOrdinal("Content")),
                    reader.IsDBNull(reader.GetOrdinal("ImageUrl")) ? null : reader.GetString(reader.GetOrdinal("ImageUrl")),
                    reader.GetInt32(reader.GetOrdinal("LikesCount")),
                    reader.GetInt32(reader.GetOrdinal("HeartsCount")),
                    reader.GetInt32(reader.GetOrdinal("CommentsCount")),
                    reader.GetDateTimeOffset(reader.GetOrdinal("CreatedAt"))
                ));
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error loading announcements for community {Id}", id);
        }

        return Ok(announcements);
    }

    // ── 9. POST COMMUNITY ANNOUNCEMENT ────────────────────────────────────────
    [HttpPost("{id:guid}/announcements")]
    public async Task<IActionResult> PostAnnouncement(Guid id, [FromBody] PostAnnouncementRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Content))
            return BadRequest(new { Message = "Content is required." });

        var userId = GetUserId();

        try
        {
            using var conn = new SqlConnection(_connectionString);
            using var cmd = new SqlCommand("dbo.sp_trans_PostCommunityAnnouncement", conn)
            {
                CommandType = CommandType.StoredProcedure
            };
            cmd.Parameters.AddWithValue("@CommunityId", id);
            var resolvedAuthorName = !string.IsNullOrWhiteSpace(request.AuthorName)
                ? request.AuthorName.Trim()
                : (User.FindFirstValue("displayName") ?? User.FindFirstValue(ClaimTypes.Name) ?? "Member");
            cmd.Parameters.AddWithValue("@AuthorUserId", userId);
            cmd.Parameters.AddWithValue("@AuthorName", resolvedAuthorName);
            cmd.Parameters.AddWithValue("@AuthorAvatar", (object?)request.AuthorAvatar ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@AuthorRole", request.AuthorRole ?? "Community Creator");
            cmd.Parameters.AddWithValue("@Title", (object?)request.Title ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@Content", request.Content.Trim());
            cmd.Parameters.AddWithValue("@ImageUrl", (object?)request.ImageUrl ?? DBNull.Value);

            await conn.OpenAsync(ct);
            using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                return Ok(new CommunityAnnouncementDto(
                    reader.GetGuid(reader.GetOrdinal("Id")),
                    reader.GetGuid(reader.GetOrdinal("CommunityId")),
                    reader.GetGuid(reader.GetOrdinal("AuthorUserId")),
                    reader.GetString(reader.GetOrdinal("AuthorName")),
                    reader.IsDBNull(reader.GetOrdinal("AuthorAvatar")) ? null : reader.GetString(reader.GetOrdinal("AuthorAvatar")),
                    reader.GetString(reader.GetOrdinal("AuthorRole")),
                    reader.IsDBNull(reader.GetOrdinal("Title")) ? null : reader.GetString(reader.GetOrdinal("Title")),
                    reader.GetString(reader.GetOrdinal("Content")),
                    reader.IsDBNull(reader.GetOrdinal("ImageUrl")) ? null : reader.GetString(reader.GetOrdinal("ImageUrl")),
                    reader.GetInt32(reader.GetOrdinal("LikesCount")),
                    reader.GetInt32(reader.GetOrdinal("HeartsCount")),
                    reader.GetInt32(reader.GetOrdinal("CommentsCount")),
                    reader.GetDateTimeOffset(reader.GetOrdinal("CreatedAt"))
                ));
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error posting announcement to community {Id}", id);
            return StatusCode(500, new { Message = "Failed to post announcement.", Error = ex.Message });
        }

        return StatusCode(500, new { Message = "Failed to post announcement." });
    }

    // ── 10. UPDATE COMMUNITY (Creator/Admin) ─────────────────────────────────
    [HttpPut("{id:guid}")]
    public async Task<IActionResult> UpdateCommunity(Guid id, [FromBody] UpdateCommunityRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();

        try
        {
            using var conn = new SqlConnection(_connectionString);
            await conn.OpenAsync(ct);

            using (var checkCmd = new SqlCommand(
                """
                SELECT c.CreatedByUserId,
                       (SELECT TOP 1 m.Role FROM dbo.tbltrans_CommunityMembers m WHERE m.CommunityId = c.Id AND m.UserId = @UserId) AS MemberRole
                FROM dbo.tbltrans_Communities c
                WHERE c.Id = @CommunityId
                """, conn))
            {
                checkCmd.Parameters.AddWithValue("@CommunityId", id);
                checkCmd.Parameters.AddWithValue("@UserId", userId);
                using var reader = await checkCmd.ExecuteReaderAsync(ct);
                if (!await reader.ReadAsync(ct))
                    return NotFound(new { Message = "Community not found." });

                var createdBy = reader.GetGuid(0);
                var memberRole = reader.IsDBNull(1) ? string.Empty : reader.GetString(1);
                if (createdBy != userId && memberRole != "Creator" && memberRole != "Admin")
                    return Forbid();
            }

            int? clampedLimit = request.GroupLimit.HasValue ? Math.Clamp(request.GroupLimit.Value, 10, 15) : null;

            using (var updateCmd = new SqlCommand(
                """
                UPDATE dbo.tbltrans_Communities
                SET Name = COALESCE(@Name, Name),
                    Description = COALESCE(@Description, Description),
                    CoverImageUrl = COALESCE(@CoverImageUrl, CoverImageUrl),
                    IconUrl = COALESCE(@IconUrl, IconUrl),
                    GroupLimit = COALESCE(@GroupLimit, GroupLimit),
                    UpdatedAt = SYSUTCDATETIME()
                WHERE Id = @CommunityId
                """, conn))
            {
                updateCmd.Parameters.AddWithValue("@CommunityId", id);
                updateCmd.Parameters.AddWithValue("@Name", string.IsNullOrWhiteSpace(request.Name) ? DBNull.Value : request.Name.Trim());
                updateCmd.Parameters.AddWithValue("@Description", request.Description != null ? request.Description.Trim() : DBNull.Value);
                updateCmd.Parameters.AddWithValue("@CoverImageUrl", (object?)request.CoverImageUrl ?? DBNull.Value);
                updateCmd.Parameters.AddWithValue("@IconUrl", (object?)request.IconUrl ?? DBNull.Value);
                updateCmd.Parameters.AddWithValue("@GroupLimit", (object?)clampedLimit ?? DBNull.Value);
                await updateCmd.ExecuteNonQueryAsync(ct);
            }

            return await GetCommunityDetails(id, ct);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error updating community {Id}", id);
            return StatusCode(500, new { Message = "Failed to update community.", Error = ex.Message });
        }
    }

    // ── 11. REMOVE MEMBER OR SELF-LEAVE ──────────────────────────────────────
    [HttpDelete("{id:guid}/members/{userId:guid}")]
    public async Task<IActionResult> RemoveCommunityMember(Guid id, Guid userId, CancellationToken ct = default)
    {
        var callerId = GetUserId();

        try
        {
            using var conn = new SqlConnection(_connectionString);
            await conn.OpenAsync(ct);

            Guid createdBy;
            string callerRole = string.Empty;
            string? targetRole = null;

            using (var checkCmd = new SqlCommand(
                """
                SELECT c.CreatedByUserId,
                       (SELECT TOP 1 m.Role FROM dbo.tbltrans_CommunityMembers m WHERE m.CommunityId = c.Id AND m.UserId = @CallerId),
                       (SELECT TOP 1 m.Role FROM dbo.tbltrans_CommunityMembers m WHERE m.CommunityId = c.Id AND m.UserId = @TargetUserId)
                FROM dbo.tbltrans_Communities c
                WHERE c.Id = @CommunityId
                """, conn))
            {
                checkCmd.Parameters.AddWithValue("@CommunityId", id);
                checkCmd.Parameters.AddWithValue("@CallerId", callerId);
                checkCmd.Parameters.AddWithValue("@TargetUserId", userId);
                using var reader = await checkCmd.ExecuteReaderAsync(ct);
                if (!await reader.ReadAsync(ct))
                    return NotFound(new { Message = "Community not found." });

                createdBy = reader.GetGuid(0);
                callerRole = reader.IsDBNull(1) ? string.Empty : reader.GetString(1);
                targetRole = reader.IsDBNull(2) ? null : reader.GetString(2);
            }

            if (targetRole is null)
                return NotFound(new { Message = "Member not found in this community." });

            if (callerId != userId)
            {
                if (createdBy != callerId && callerRole != "Creator" && callerRole != "Admin")
                    return Forbid();
            }

            if (targetRole == "Creator" || createdBy == userId)
                return BadRequest(new { Message = "Community creator cannot be removed." });

            using (var delCmd = new SqlCommand(
                """
                DELETE FROM dbo.tbltrans_CommunityMembers WHERE CommunityId = @CommunityId AND UserId = @TargetUserId;
                UPDATE dbo.tbltrans_Communities
                SET TotalMembersCount = CASE WHEN TotalMembersCount > 1 THEN TotalMembersCount - 1 ELSE 1 END,
                    UpdatedAt = SYSUTCDATETIME()
                WHERE Id = @CommunityId;
                """, conn))
            {
                delCmd.Parameters.AddWithValue("@CommunityId", id);
                delCmd.Parameters.AddWithValue("@TargetUserId", userId);
                await delCmd.ExecuteNonQueryAsync(ct);
            }

            return Ok(new { Success = true, CommunityId = id, UserId = userId });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error removing member {UserId} from community {Id}", userId, id);
            return StatusCode(500, new { Message = "Failed to remove community member.", Error = ex.Message });
        }
    }

    // ── 12. START COMMUNITY CONFERENCE CALL ──────────────────────────────────
    [HttpPost("{id:guid}/call/start")]
    public async Task<IActionResult> StartCommunityCall(Guid id, [FromBody] StartCommunityCallRequest request, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var communityCode = id.ToString("N"); // 32 chars, fits Room.MeetingCode(32)

        string communityName;
        bool isMember;

        try
        {
            using var conn = new SqlConnection(_connectionString);
            await conn.OpenAsync(ct);
            using var cmd = new SqlCommand(
                """
                SELECT c.Name,
                       CASE WHEN c.CreatedByUserId = @UserId OR EXISTS (
                           SELECT 1 FROM dbo.tbltrans_CommunityMembers m WHERE m.CommunityId = c.Id AND m.UserId = @UserId
                       ) THEN 1 ELSE 0 END
                FROM dbo.tbltrans_Communities c
                WHERE c.Id = @CommunityId
                """, conn);
            cmd.Parameters.AddWithValue("@CommunityId", id);
            cmd.Parameters.AddWithValue("@UserId", userId);
            using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
                return NotFound(new { Message = "Community not found." });

            communityName = reader.GetString(0);
            isMember = reader.GetInt32(1) == 1;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error verifying community {Id} for call start", id);
            return StatusCode(500, new { Message = "Failed to verify community.", Error = ex.Message });
        }

        if (!isMember)
            return Forbid();

        var activeRoom = await _dbContext.Rooms
            .Include(r => r.Participants)
            .FirstOrDefaultAsync(r => r.MeetingCode == communityCode && r.Status == "Active", ct);

        if (activeRoom is not null)
        {
            if (!activeRoom.Participants.Any(p => p.UserId == userId && p.LeftAt == null))
            {
                activeRoom.Participants.Add(new RoomParticipant
                {
                    UserId = userId,
                    Role = "Participant",
                    IsVideoEnabled = request.IsVideo
                });
                await _dbContext.SaveChangesAsync(ct);
            }

            return Ok(new
            {
                roomId = activeRoom.Id,
                roomName = activeRoom.Name,
                isVideo = activeRoom.RoomType.Equals("Video", StringComparison.OrdinalIgnoreCase),
                groupId = request.GroupId,
                meetingCode = activeRoom.MeetingCode
            });
        }

        var roomType = request.IsVideo ? "Video" : "Voice";
        var rawRoomName = $"{communityName} {roomType} Call";
        var roomName = rawRoomName.Length > 150 ? rawRoomName[..150] : rawRoomName;

        var room = new Room
        {
            Id = Guid.NewGuid(),
            Name = roomName,
            RoomType = roomType,
            Status = "Active",
            CreatedByUserId = userId,
            MeetingCode = communityCode,
            MaxParticipants = 50,
            CreatedAt = DateTimeOffset.UtcNow
        };

        room.Participants.Add(new RoomParticipant
        {
            UserId = userId,
            Role = "Host",
            IsSpeaking = true,
            IsVideoEnabled = request.IsVideo
        });

        _dbContext.Rooms.Add(room);
        await _dbContext.SaveChangesAsync(ct);

        return Ok(new
        {
            roomId = room.Id,
            roomName = room.Name,
            isVideo = request.IsVideo,
            groupId = request.GroupId,
            meetingCode = room.MeetingCode
        });
    }

    // ── 13. GET ACTIVE COMMUNITY CONFERENCE CALL ─────────────────────────────
    [HttpGet("{id:guid}/call/active")]
    public async Task<IActionResult> GetActiveCommunityCall(Guid id, CancellationToken ct = default)
    {
        var communityCode = id.ToString("N");

        var room = await _dbContext.Rooms
            .AsNoTracking()
            .Include(r => r.Participants)
            .Where(r => r.MeetingCode == communityCode && r.Status == "Active")
            .OrderByDescending(r => r.CreatedAt)
            .FirstOrDefaultAsync(ct);

        if (room is null)
        {
            return Ok(new
            {
                active = false,
                roomId = (Guid?)null,
                roomName = (string?)null,
                isVideo = false,
                participantsCount = 0
            });
        }

        return Ok(new
        {
            active = true,
            roomId = room.Id,
            roomName = room.Name,
            isVideo = room.RoomType.Equals("Video", StringComparison.OrdinalIgnoreCase),
            participantsCount = room.Participants.Count(p => p.LeftAt == null),
            createdAt = room.CreatedAt
        });
    }
}

// ── DTO DEFINITIONS ──────────────────────────────────────────────────────────
public sealed record CommunitySummaryDto(
    Guid Id,
    string Name,
    string? Description,
    string? CoverImageUrl,
    string? IconUrl,
    int GroupLimit,
    int CurrentGroupsCount,
    int TotalMembersCount,
    string CreatorName,
    string? CreatorAvatar,
    bool IsMember,
    DateTimeOffset CreatedAt
);

public sealed record CommunityDetailDto(
    Guid Id,
    string Name,
    string? Description,
    string? CoverImageUrl,
    string? IconUrl,
    int GroupLimit,
    int CurrentGroupsCount,
    int AdminsCount,
    int TotalMembersCount,
    string CreatorName,
    string? CreatorAvatar,
    bool IsMember,
    string UserRole,
    DateTimeOffset CreatedAt
);

public sealed record CommunityGroupDto(
    Guid Id,
    Guid CommunityId,
    string GroupName,
    string? Description,
    string? IconUrl,
    bool IsPublic,
    int OrderIndex,
    int MembersCount,
    DateTimeOffset CreatedAt
);

public sealed record CommunityMemberDto(
    Guid Id,
    Guid CommunityId,
    Guid UserId,
    string DisplayName,
    string? AvatarUrl,
    string Role,
    bool IsOnline,
    DateTimeOffset JoinedAt
);

public sealed record CommunityAnnouncementDto(
    Guid Id,
    Guid CommunityId,
    Guid AuthorUserId,
    string AuthorName,
    string? AuthorAvatar,
    string AuthorRole,
    string? Title,
    string Content,
    string? ImageUrl,
    int LikesCount,
    int HeartsCount,
    int CommentsCount,
    DateTimeOffset CreatedAt
);

public sealed record CreateCommunityRequest(
    string Name,
    string? Description,
    string? CoverImageUrl,
    string? IconUrl,
    int GroupLimit,
    string? CreatorName,
    string? CreatorAvatar,
    string? FirstGroupName,
    string? FirstGroupDescription,
    bool FirstGroupIsPublic = true
);

public sealed record AddCommunityGroupRequest(
    string GroupName,
    string? Description,
    string? IconUrl,
    bool IsPublic = true
);

public sealed record PostAnnouncementRequest(
    string? Title,
    string Content,
    string? ImageUrl,
    string? AuthorName,
    string? AuthorAvatar,
    string? AuthorRole
);

public sealed record UpdateCommunityRequest(
    string? Name = null,
    string? Description = null,
    string? CoverImageUrl = null,
    string? IconUrl = null,
    int? GroupLimit = null
);

public sealed record StartCommunityCallRequest(
    bool IsVideo = false,
    Guid? GroupId = null
);

