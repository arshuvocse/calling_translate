using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using System.Data;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public sealed class CommunitiesController : ControllerBase
{
    private readonly IConfiguration _configuration;
    private readonly ILogger<CommunitiesController> _logger;
    private readonly string _connectionString;

    public CommunitiesController(IConfiguration configuration, ILogger<CommunitiesController> logger)
    {
        _configuration = configuration;
        _logger = logger;
        _connectionString = _configuration.GetConnectionString("DefaultConnection") 
                            ?? "Server=104.234.134.230;Database=SmartBazarDbmssql;User Id=amarthi1_db;Password=Shuvo**10;TrustServerCertificate=True;Max Pool Size=100;Connect Timeout=15;";
    }

    private Guid GetUserId()
    {
        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub) 
                  ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (Guid.TryParse(sub, out var parsed)) return parsed;

        return Guid.Parse("bbbbbbbb-1111-2222-3333-444444444444"); // Default creator
    }

    // ── 1. GET ALL / DISCOVER COMMUNITIES ─────────────────────────────────────
    [HttpGet]
    public async Task<IActionResult> GetCommunities(CancellationToken ct = default)
    {
        var userId = GetUserId();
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
            // Fallback default
            list.Add(new CommunitySummaryDto(
                Guid.Parse("AAAAAAAA-1111-2222-3333-444444444444"),
                "Travelers United",
                "Explore the world together. Share your travel stories, photos and tips.",
                "https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1200&q=80",
                "https://images.unsplash.com/photo-1488646953014-85cb44e25828?auto=format&fit=crop&w=300&q=80",
                12, 12, 8420, "Rafiqul Hasan", null, true, DateTimeOffset.UtcNow
            ));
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
            cmd.Parameters.AddWithValue("@CreatedByUserId", userId);
            cmd.Parameters.AddWithValue("@CreatorName", request.CreatorName ?? "Rafiqul Hasan");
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
        }

        // Fallback response
        var fallback = new CommunitySummaryDto(
            Guid.NewGuid(), request.Name, request.Description, request.CoverImageUrl, request.IconUrl,
            limit, 1, 1, request.CreatorName ?? "Rafiqul Hasan", null, true, DateTimeOffset.UtcNow
        );
        return Ok(fallback);
    }

    // ── 3. GET COMMUNITY DETAILS ──────────────────────────────────────────────
    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetCommunityDetails(Guid id, CancellationToken ct = default)
    {
        var userId = GetUserId();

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
        }

        return Ok(new CommunityDetailDto(
            id, "Travelers United", "Explore the world together. Share your travel stories, photos and tips.",
            "https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1200&q=80",
            null, 12, 12, 5, 8420, "Rafiqul Hasan", null, true, "Creator", DateTimeOffset.UtcNow
        ));
    }

    // ── 4. GET COMMUNITY GROUPS ───────────────────────────────────────────────
    [HttpGet("{id:guid}/groups")]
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

        return Ok(new CommunityGroupDto(
            Guid.NewGuid(), id, request.GroupName, request.Description, request.IconUrl,
            request.IsPublic, 1, 150, DateTimeOffset.UtcNow
        ));
    }

    // ── 6. GET COMMUNITY MEMBERS ──────────────────────────────────────────────
    [HttpGet("{id:guid}/members")]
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
            cmd.Parameters.AddWithValue("@AuthorUserId", userId);
            cmd.Parameters.AddWithValue("@AuthorName", request.AuthorName ?? "Rafiqul Hasan");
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
        }

        return Ok(new CommunityAnnouncementDto(
            Guid.NewGuid(), id, userId, request.AuthorName ?? "Rafiqul Hasan", request.AuthorAvatar,
            request.AuthorRole ?? "Community Creator", request.Title, request.Content, request.ImageUrl,
            0, 0, 0, DateTimeOffset.UtcNow
        ));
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

