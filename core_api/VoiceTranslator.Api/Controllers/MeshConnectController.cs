using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/mesh")]
public sealed class MeshConnectController(ISqlDapperRepository dapperRepo, ILogger<MeshConnectController> logger) : ControllerBase
{
    private Guid GetUserId()
    {
        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub)
                  ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(sub, out var parsed) ? parsed : Guid.Empty;
    }

    private string GetUserDisplayName(string? requestedName)
    {
        if (!string.IsNullOrWhiteSpace(requestedName)) return requestedName.Trim();
        var claimName = User.FindFirstValue("displayName") ?? User.FindFirstValue(ClaimTypes.Name);
        return !string.IsNullOrWhiteSpace(claimName) ? claimName.Trim() : "Mesh User";
    }

    private string GetDefaultDeviceId(Guid userId)
    {
        if (userId == Guid.Empty) return "MC-LOCAL";
        var hex = userId.ToString("N").ToUpperInvariant();
        return $"MC-{hex[..6]}";
    }

    /// <summary>
    /// Get nearby active mesh devices discovered over BLE / WiFi Direct
    /// </summary>
    [HttpGet("devices")]
    public async Task<IActionResult> GetNearbyDevices(CancellationToken cancellationToken)
    {
        try
        {
            var devices = await dapperRepo.QuerySqlAsync<MeshDeviceDto>(
                """
                SELECT 
                    Id, DeviceIdentifier, DisplayName, HardwareAddress,
                    DistanceMeters, SignalBars, BatteryPercent, IsActive,
                    IsDirectPeer, HopCount, Latitude, Longitude, AltitudeMeters,
                    LocationAddress, LastSeenAt
                FROM dbo.tbltrans_MeshDevices
                WHERE IsActive = 1
                ORDER BY DistanceMeters ASC;
                """,
                null,
                cancellationToken);

            return Ok(devices);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error getting nearby mesh devices.");
            return StatusCode(500, new { message = "Error loading mesh devices", error = ex.Message });
        }
    }

    /// <summary>
    /// Rescan for nearby mesh devices (Simulates BLE/WiFi-Direct ping refresh)
    /// </summary>
    [HttpPost("rescan")]
    [HttpPost("devices/rescan")]
    public async Task<IActionResult> RescanDevices(CancellationToken cancellationToken)
    {
        try
        {
            var userId = GetUserId();
            if (userId != Guid.Empty)
            {
                var deviceId = GetDefaultDeviceId(userId);
                var displayName = GetUserDisplayName(null);

                await dapperRepo.ExecuteSqlAsync(
                    """
                    IF EXISTS (SELECT 1 FROM dbo.tbltrans_MeshDevices WHERE DeviceIdentifier = @DeviceIdentifier)
                    BEGIN
                        UPDATE dbo.tbltrans_MeshDevices
                        SET UserId = @UserId,
                            DisplayName = @DisplayName,
                            IsActive = 1,
                            IsDirectPeer = 1,
                            SignalBars = 5,
                            LastSeenAt = SYSUTCDATETIME()
                        WHERE DeviceIdentifier = @DeviceIdentifier;
                    END
                    ELSE
                    BEGIN
                        INSERT INTO dbo.tbltrans_MeshDevices (
                            Id, UserId, DeviceIdentifier, DisplayName, DistanceMeters, SignalBars, BatteryPercent,
                            IsActive, IsDirectPeer, HopCount, Latitude, Longitude, AltitudeMeters, LocationAddress,
                            LastSeenAt, CreatedAt
                        ) VALUES (
                            NEWID(), @UserId, @DeviceIdentifier, @DisplayName, 0, 5, 100,
                            1, 1, 0, 0, 0, 0, 'Local Mesh Range',
                            SYSUTCDATETIME(), SYSUTCDATETIME()
                        );
                    END
                    """,
                    new
                    {
                        UserId = userId,
                        DeviceIdentifier = deviceId,
                        DisplayName = displayName
                    },
                    cancellationToken);
            }

            var devices = await dapperRepo.QuerySqlAsync<MeshDeviceDto>(
                """
                SELECT 
                    Id, DeviceIdentifier, DisplayName, HardwareAddress,
                    DistanceMeters, SignalBars, BatteryPercent, IsActive,
                    IsDirectPeer, HopCount, Latitude, Longitude, AltitudeMeters,
                    LocationAddress, LastSeenAt
                FROM dbo.tbltrans_MeshDevices
                WHERE IsActive = 1
                ORDER BY DistanceMeters ASC;
                """,
                null,
                cancellationToken);

            return Ok(new
            {
                status = "success",
                devicesFound = devices.Count(),
                scannedAt = DateTimeOffset.UtcNow,
                devices
            });
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error rescanning mesh network.");
            return StatusCode(500, new { message = "Error rescanning devices", error = ex.Message });
        }
    }

    /// <summary>
    /// Get list of conversations (Direct, Group, Broadcast)
    /// </summary>
    [HttpGet("conversations")]
    public async Task<IActionResult> GetConversations([FromQuery] string? category, CancellationToken cancellationToken)
    {
        try
        {
            var userId = GetUserId();
            var deviceId = GetDefaultDeviceId(userId);

            var convs = await dapperRepo.QuerySqlAsync<MeshConversationDto>(
                """
                SELECT 
                    c.Id, c.ConversationId, c.Title, c.Category, c.DistanceMeters,
                    c.LastMessage, c.LastMessageTime, c.LastMessageAt, c.UnreadCount, c.IsEncrypted
                FROM dbo.tbltrans_MeshConversations c
                WHERE (@Category IS NULL OR @Category = 'all' OR c.Category = @Category)
                  AND EXISTS (
                      SELECT 1
                      FROM dbo.tbltrans_MeshMessages m
                      WHERE m.ConversationId = c.ConversationId
                        AND ((@UserId IS NOT NULL AND m.SenderUserId = @UserId) OR m.SenderDeviceId = @DeviceId)
                  )
                ORDER BY c.LastMessageAt DESC;
                """,
                new
                {
                    Category = category,
                    UserId = userId == Guid.Empty ? (Guid?)null : userId,
                    DeviceId = deviceId
                },
                cancellationToken);

            return Ok(convs);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error getting mesh conversations.");
            return StatusCode(500, new { message = "Error loading conversations", error = ex.Message });
        }
    }

    /// <summary>
    /// Get chat history for a mesh conversation
    /// </summary>
    [HttpGet("conversations/{conversationId}/messages")]
    public async Task<IActionResult> GetMessages([FromRoute] string conversationId, CancellationToken cancellationToken)
    {
        try
        {
            var msgs = await dapperRepo.QuerySqlAsync<MeshMessageDto>(
                """
                SELECT 
                    Id, MessageId, ConversationId, SenderDeviceId, SenderName,
                    SenderUserId, Content, IsIncoming, IsEncrypted, HopCount,
                    TimeString, OfflineTimestamp, SyncedToCloudAt
                FROM dbo.tbltrans_MeshMessages
                WHERE ConversationId = @ConversationId
                ORDER BY OfflineTimestamp ASC;
                """,
                new { ConversationId = conversationId },
                cancellationToken);

            return Ok(msgs);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error getting messages for conversation {ConversationId}", conversationId);
            return StatusCode(500, new { message = "Error loading messages", error = ex.Message });
        }
    }

    /// <summary>
    /// Send a new message or sync store-and-forward messages from offline queue
    /// </summary>
    [HttpPost("messages")]
    [HttpPost("conversations/{conversationId}/messages")]
    public async Task<IActionResult> SendMessage(
        [FromBody] SendMeshMessageRequest request,
        [FromRoute] string? conversationId = null,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var msgId = string.IsNullOrWhiteSpace(request.MessageId) ? $"msg_{Guid.NewGuid():N}" : request.MessageId;
            var targetConversationId = !string.IsNullOrWhiteSpace(conversationId) 
                ? conversationId 
                : (!string.IsNullOrWhiteSpace(request.ConversationId) ? request.ConversationId : "conv_direct");
            var now = DateTimeOffset.UtcNow;
            var timeStr = now.ToString("hh:mm tt");

            var userId = GetUserId();
            var senderDeviceId = string.IsNullOrWhiteSpace(request.SenderDeviceId) ? GetDefaultDeviceId(userId) : request.SenderDeviceId.Trim();
            var senderName = GetUserDisplayName(request.SenderName);
            var convCategory = !string.IsNullOrWhiteSpace(request.Category)
                ? request.Category.Trim().ToLowerInvariant()
                : (targetConversationId.StartsWith("grp_", StringComparison.OrdinalIgnoreCase)
                    ? "group"
                    : (targetConversationId.Contains("broadcast", StringComparison.OrdinalIgnoreCase) ? "broadcast" : "direct"));
            var convTitle = !string.IsNullOrWhiteSpace(request.Title)
                ? request.Title.Trim()
                : targetConversationId;

            await dapperRepo.ExecuteSqlAsync(
                """
                IF EXISTS (SELECT 1 FROM dbo.tbltrans_MeshConversations WHERE ConversationId = @ConversationId)
                BEGIN
                    UPDATE dbo.tbltrans_MeshConversations
                    SET LastMessage = @Content,
                        LastMessageTime = @TimeString,
                        LastMessageAt = SYSUTCDATETIME()
                    WHERE ConversationId = @ConversationId;
                END
                ELSE
                BEGIN
                    INSERT INTO dbo.tbltrans_MeshConversations (
                        Id, ConversationId, Title, Category, DistanceMeters,
                        LastMessage, LastMessageTime, LastMessageAt, UnreadCount, IsEncrypted, CreatedAt
                    ) VALUES (
                        NEWID(), @ConversationId, @ConversationTitle, @ConversationCategory, 0,
                        @Content, @TimeString, SYSUTCDATETIME(), 0, @IsEncrypted, SYSUTCDATETIME()
                    );
                END

                INSERT INTO dbo.tbltrans_MeshMessages (
                    Id, MessageId, ConversationId, SenderDeviceId, SenderName,
                    SenderUserId, Content, IsIncoming, IsEncrypted, HopCount,
                    TimeString, OfflineTimestamp, SyncedToCloudAt
                ) VALUES (
                    NEWID(), @MessageId, @ConversationId, @SenderDeviceId, @SenderName,
                    @SenderUserId, @Content, 0, @IsEncrypted, @HopCount,
                    @TimeString, @OfflineTimestamp, SYSUTCDATETIME()
                );
                """,
                new
                {
                    MessageId = msgId,
                    ConversationId = targetConversationId,
                    ConversationTitle = convTitle,
                    ConversationCategory = convCategory,
                    SenderDeviceId = senderDeviceId,
                    SenderName = senderName,
                    SenderUserId = userId == Guid.Empty ? (Guid?)null : userId,
                    request.Content,
                    IsEncrypted = request.IsEncrypted ? 1 : 0,
                    HopCount = request.HopCount <= 0 ? 1 : request.HopCount,
                    TimeString = timeStr,
                    OfflineTimestamp = request.OfflineTimestamp ?? now
                },
                cancellationToken);

            return Ok(new
            {
                messageId = msgId,
                status = "sent",
                timeString = timeStr,
                synced = true
            });
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error sending mesh message.");
            return StatusCode(500, new { message = "Error sending message", error = ex.Message });
        }
    }

    /// <summary>
    /// Dispatch / Broadcast Emergency SOS Alert to all mesh nodes and log to DB
    /// </summary>
    [HttpPost("sos")]
    public async Task<IActionResult> SendSosAlert([FromBody] SendSosRequest request, CancellationToken cancellationToken)
    {
        try
        {
            var userId = GetUserId();
            var alertId = string.IsNullOrWhiteSpace(request.AlertId) ? $"sos_{Guid.NewGuid():N}" : request.AlertId;
            var senderDeviceId = string.IsNullOrWhiteSpace(request.SenderDeviceId) ? GetDefaultDeviceId(userId) : request.SenderDeviceId.Trim();
            var senderName = GetUserDisplayName(request.SenderName);

            var activeDevicesCount = (await dapperRepo.QuerySqlAsync<int>(
                "SELECT COUNT(1) FROM dbo.tbltrans_MeshDevices WHERE IsActive = 1;",
                null, cancellationToken)).FirstOrDefault();

            await dapperRepo.ExecuteSqlAsync(
                """
                INSERT INTO dbo.tbltrans_MeshSosAlerts (
                    Id, AlertId, SenderDeviceId, SenderName, SenderUserId,
                    EmergencyMessage, Latitude, Longitude, AltitudeMeters,
                    LocationAddress, Status, DispatchedDevicesCount, CreatedAt
                ) VALUES (
                    NEWID(), @AlertId, @SenderDeviceId, @SenderName, @SenderUserId,
                    @EmergencyMessage, @Latitude, @Longitude, @AltitudeMeters,
                    @LocationAddress, 'Active', @DispatchedCount, SYSUTCDATETIME()
                );
                """,
                new
                {
                    AlertId = alertId,
                    SenderDeviceId = senderDeviceId,
                    SenderName = senderName,
                    SenderUserId = userId == Guid.Empty ? (Guid?)null : userId,
                    request.EmergencyMessage,
                    request.Latitude,
                    request.Longitude,
                    request.AltitudeMeters,
                    LocationAddress = string.IsNullOrWhiteSpace(request.LocationAddress) ? "Local Mesh Coordinates" : request.LocationAddress.Trim(),
                    DispatchedCount = activeDevicesCount
                },
                cancellationToken);

            return Ok(new
            {
                alertId,
                status = "Dispatched",
                dispatchedToDevices = activeDevicesCount,
                message = "Emergency SOS alert dispatched to active mesh nodes.",
                createdAt = DateTimeOffset.UtcNow
            });
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error broadcasting SOS alert.");
            return StatusCode(500, new { message = "Error dispatching SOS", error = ex.Message });
        }
    }

    /// <summary>
    /// Get Active Emergency SOS Alerts
    /// </summary>
    [HttpGet("sos/active")]
    public async Task<IActionResult> GetActiveSos(CancellationToken cancellationToken)
    {
        try
        {
            var alerts = await dapperRepo.QuerySqlAsync<MeshSosAlertDto>(
                """
                SELECT TOP 20
                    Id, AlertId, SenderDeviceId, SenderName, EmergencyMessage,
                    Latitude, Longitude, AltitudeMeters, LocationAddress, Status,
                    DispatchedDevicesCount, CreatedAt
                FROM dbo.tbltrans_MeshSosAlerts
                ORDER BY CreatedAt DESC;
                """,
                null,
                cancellationToken);

            return Ok(alerts);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error getting active SOS alerts.");
            return StatusCode(500, new { message = "Error loading SOS alerts", error = ex.Message });
        }
    }

    /// <summary>
    /// Get User Mesh Profile Statistics (Matching Babu Sarder UI mockup)
    /// </summary>
    [HttpGet("stats")]
    public async Task<IActionResult> GetMeshStats(CancellationToken cancellationToken)
    {
        try
        {
            var userId = GetUserId();
            var deviceId = GetDefaultDeviceId(userId);
            var scopeParams = new
            {
                UserId = userId == Guid.Empty ? (Guid?)null : userId,
                DeviceId = deviceId
            };

            var devicesCount = (await dapperRepo.QuerySqlAsync<int>(
                "SELECT COUNT(1) FROM dbo.tbltrans_MeshDevices WHERE IsActive = 1;",
                null, cancellationToken)).FirstOrDefault();

            var groupsCount = (await dapperRepo.QuerySqlAsync<int>(
                """
                SELECT COUNT(1)
                FROM dbo.tbltrans_MeshConversations c
                WHERE c.Category = 'group'
                  AND EXISTS (
                      SELECT 1
                      FROM dbo.tbltrans_MeshMessages m
                      WHERE m.ConversationId = c.ConversationId
                        AND ((@UserId IS NOT NULL AND m.SenderUserId = @UserId) OR m.SenderDeviceId = @DeviceId)
                  );
                """,
                scopeParams, cancellationToken)).FirstOrDefault();

            var messagesCount = (await dapperRepo.QuerySqlAsync<int>(
                """
                SELECT COUNT(1)
                FROM dbo.tbltrans_MeshMessages
                WHERE (@UserId IS NOT NULL AND SenderUserId = @UserId) OR SenderDeviceId = @DeviceId;
                """,
                scopeParams, cancellationToken)).FirstOrDefault();

            var sosCount = (await dapperRepo.QuerySqlAsync<int>(
                """
                SELECT COUNT(1)
                FROM dbo.tbltrans_MeshSosAlerts
                WHERE (@UserId IS NOT NULL AND SenderUserId = @UserId) OR SenderDeviceId = @DeviceId;
                """,
                scopeParams, cancellationToken)).FirstOrDefault();

            return Ok(new MeshUserStatsDto
            {
                DeviceIdentifier = GetDefaultDeviceId(userId),
                DisplayName = GetUserDisplayName(null),
                IsOfflineModeActive = true,
                TotalConnections = devicesCount,
                TotalGroups = groupsCount,
                TotalMessages = messagesCount,
                TotalSosSent = sosCount,
                CurrentLatitude = 0m,
                CurrentLongitude = 0m,
                CurrentAltitudeMeters = 0m,
                LocationAddress = "Local Mesh Range"
            });
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error loading mesh stats.");
            return StatusCode(500, new { message = "Error loading stats", error = ex.Message });
        }
    }
}

// ===============================================================================
// DTOs
// ===============================================================================

public sealed class MeshDeviceDto
{
    public Guid Id { get; set; }
    public string DeviceIdentifier { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public string? HardwareAddress { get; set; }
    public int DistanceMeters { get; set; }
    public int SignalBars { get; set; }
    public int BatteryPercent { get; set; }
    public bool IsActive { get; set; }
    public bool IsDirectPeer { get; set; }
    public int HopCount { get; set; }
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
    public decimal AltitudeMeters { get; set; }
    public string LocationAddress { get; set; } = string.Empty;
    public DateTimeOffset LastSeenAt { get; set; }
}

public sealed class MeshConversationDto
{
    public Guid Id { get; set; }
    public string ConversationId { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Category { get; set; } = "direct";
    public int DistanceMeters { get; set; }
    public string LastMessage { get; set; } = string.Empty;
    public string LastMessageTime { get; set; } = string.Empty;
    public DateTimeOffset LastMessageAt { get; set; }
    public int UnreadCount { get; set; }
    public bool IsEncrypted { get; set; }
}

public sealed class MeshMessageDto
{
    public Guid Id { get; set; }
    public string MessageId { get; set; } = string.Empty;
    public string ConversationId { get; set; } = string.Empty;
    public string SenderDeviceId { get; set; } = string.Empty;
    public string SenderName { get; set; } = string.Empty;
    public Guid? SenderUserId { get; set; }
    public string Content { get; set; } = string.Empty;
    public bool IsIncoming { get; set; }
    public bool IsEncrypted { get; set; }
    public int HopCount { get; set; }
    public string TimeString { get; set; } = string.Empty;
    public DateTimeOffset OfflineTimestamp { get; set; }
    public DateTimeOffset SyncedToCloudAt { get; set; }
}

public sealed class SendMeshMessageRequest
{
    public string? MessageId { get; set; }
    public string ConversationId { get; set; } = string.Empty;
    public string? Title { get; set; }
    public string? Category { get; set; }
    public string? SenderDeviceId { get; set; }
    public string? SenderName { get; set; }
    public string Content { get; set; } = string.Empty;
    public bool IsEncrypted { get; set; } = true;
    public int HopCount { get; set; } = 1;
    public DateTimeOffset? OfflineTimestamp { get; set; }
}

public sealed class SendSosRequest
{
    public string? AlertId { get; set; }
    public string? SenderDeviceId { get; set; }
    public string? SenderName { get; set; }
    public string EmergencyMessage { get; set; } = string.Empty;
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
    public decimal AltitudeMeters { get; set; }
    public string? LocationAddress { get; set; }
}

public sealed class MeshSosAlertDto
{
    public Guid Id { get; set; }
    public string AlertId { get; set; } = string.Empty;
    public string SenderDeviceId { get; set; } = string.Empty;
    public string SenderName { get; set; } = string.Empty;
    public string EmergencyMessage { get; set; } = string.Empty;
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
    public decimal AltitudeMeters { get; set; }
    public string LocationAddress { get; set; } = string.Empty;
    public string Status { get; set; } = "Active";
    public int DispatchedDevicesCount { get; set; }
    public DateTimeOffset CreatedAt { get; set; }
}

public sealed class MeshUserStatsDto
{
    public string DeviceIdentifier { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public bool IsOfflineModeActive { get; set; }
    public int TotalConnections { get; set; }
    public int TotalGroups { get; set; }
    public int TotalMessages { get; set; }
    public int TotalSosSent { get; set; }
    public decimal CurrentLatitude { get; set; }
    public decimal CurrentLongitude { get; set; }
    public decimal CurrentAltitudeMeters { get; set; }
    public string LocationAddress { get; set; } = string.Empty;
}
