using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Services;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/exchange")]
public sealed class ExchangeEscrowController(
    ISqlDapperRepository dapperRepo,
    FinancialSecurityManager securityManager) : ControllerBase
{
    private Guid GetUserId()
    {
        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub)
                  ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(sub, out var parsed) && parsed != Guid.Empty
            ? parsed
            : throw new UnauthorizedAccessException("Authenticated user id is missing.");
    }

    [HttpGet("wallet")]
    public async Task<IActionResult> GetWallet(CancellationToken cancellationToken)
    {
        var userId = GetUserId();

        try
        {
            var wallet = await dapperRepo.QueryFirstSpAsync<ExchangeWalletDto>(
                "sp_trans_GetOrCreateExchangeWallet",
                new { UserId = userId },
                cancellationToken);

            if (wallet != null) return Ok(wallet);
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error loading wallet.", Error = ex.Message });
        }

        return NotFound(new { Message = "Exchange wallet could not be retrieved or initialized." });
    }

    [HttpPost("wallet/topup")]
    public async Task<IActionResult> TopUpWallet([FromBody] EscrowTopUpRequest request, CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var clientIp = HttpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";

        if (Request.Headers.TryGetValue("Idempotency-Key", out var idempVal) &&
            securityManager.TryGetIdempotentResponse(idempVal.ToString(), out var cached))
        {
            return Ok(System.Text.Json.JsonSerializer.Deserialize<ExchangeWalletDto>(cached!));
        }

        using (await securityManager.AcquireUserLockAsync(userId, cancellationToken))
        {
            try
            {
                var amount = Math.Max(1.00m, request.AmountUsd);
                await dapperRepo.QueryFirstSpAsync<ExchangeWalletDto>(
                    "sp_trans_GetOrCreateExchangeWallet",
                    new { UserId = userId },
                    cancellationToken);

                await dapperRepo.ExecuteSqlAsync(
                    "UPDATE dbo.tbltrans_ExchangeWallets SET TotalBalance = TotalBalance + @Amount, AvailableBalance = AvailableBalance + @Amount WHERE UserId = @UserId",
                    new { Amount = amount, UserId = userId },
                    cancellationToken);

                var updated = await dapperRepo.QueryFirstSpAsync<ExchangeWalletDto>(
                    "sp_trans_GetOrCreateExchangeWallet",
                    new { UserId = userId },
                    cancellationToken);

                securityManager.RecordAudit(userId, "WALLET_TOPUP", amount, clientIp, "SUCCESS", "Escrow wallet balance credited.");

                if (Request.Headers.TryGetValue("Idempotency-Key", out var keyVal))
                {
                    securityManager.CacheIdempotentResponse(keyVal.ToString(), System.Text.Json.JsonSerializer.Serialize(updated));
                }

                return Ok(updated);
            }
            catch (Exception ex)
            {
                securityManager.RecordAudit(userId, "WALLET_TOPUP", request.AmountUsd, clientIp, "FAILED", ex.Message);
                return StatusCode(500, new { Message = "Database error topping up escrow wallet.", Error = ex.Message });
            }
        }
    }

    [HttpPost("wallet/withdraw")]
    public async Task<IActionResult> WithdrawWallet([FromBody] EscrowWithdrawRequest request, CancellationToken cancellationToken)
    {
        if (request.AmountUsd <= 0)
        {
            return BadRequest(new { Message = "Withdrawal amount must be greater than zero." });
        }

        var userId = GetUserId();
        var clientIp = HttpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";

        if (Request.Headers.TryGetValue("Idempotency-Key", out var idempVal) &&
            securityManager.TryGetIdempotentResponse(idempVal.ToString(), out var cached))
        {
            return Ok(System.Text.Json.JsonSerializer.Deserialize<ExchangeWalletDto>(cached!));
        }

        // Anti-Reentrancy Concurrency Lock per user (prevents parallel double-spend drain)
        using (await securityManager.AcquireUserLockAsync(userId, cancellationToken))
        {
            try
            {
                var wallet = await dapperRepo.QueryFirstSpAsync<ExchangeWalletDto>(
                    "sp_trans_GetOrCreateExchangeWallet",
                    new { UserId = userId },
                    cancellationToken);

                if (wallet == null || wallet.AvailableBalance < request.AmountUsd)
                {
                    securityManager.RecordAudit(userId, "WALLET_WITHDRAW", request.AmountUsd, clientIp, "REJECTED", "Insufficient balance.");
                    return BadRequest(new { Message = "Insufficient available balance in escrow wallet." });
                }

                // Atomic balance decrement: AvailableBalance >= @Amount ensures race condition is mathematically impossible
                var affected = await dapperRepo.ExecuteSqlAsync(
                    "UPDATE dbo.tbltrans_ExchangeWallets SET TotalBalance = TotalBalance - @Amount, AvailableBalance = AvailableBalance - @Amount WHERE UserId = @UserId AND AvailableBalance >= @Amount",
                    new { Amount = request.AmountUsd, UserId = userId },
                    cancellationToken);

                if (affected == 0)
                {
                    securityManager.RecordAudit(userId, "WALLET_WITHDRAW", request.AmountUsd, clientIp, "BLOCKED_RACE_CONDITION", "Atomic lock detected concurrent balance mutation.");
                    return BadRequest(new { Message = "Transaction blocked: Concurrent balance update collision prevented." });
                }

                var updated = await dapperRepo.QueryFirstSpAsync<ExchangeWalletDto>(
                    "sp_trans_GetOrCreateExchangeWallet",
                    new { UserId = userId },
                    cancellationToken);

                securityManager.RecordAudit(userId, "WALLET_WITHDRAW", request.AmountUsd, clientIp, "SUCCESS", "Withdrawal processed atomically.");

                if (Request.Headers.TryGetValue("Idempotency-Key", out var keyVal))
                {
                    securityManager.CacheIdempotentResponse(keyVal.ToString(), System.Text.Json.JsonSerializer.Serialize(updated));
                }

                return Ok(updated);
            }
            catch (Exception ex)
            {
                securityManager.RecordAudit(userId, "WALLET_WITHDRAW", request.AmountUsd, clientIp, "ERROR", ex.Message);
                return StatusCode(500, new { Message = "Database error withdrawing from escrow wallet.", Error = ex.Message });
            }
        }
    }

    [HttpGet("agents")]
    public async Task<IActionResult> GetAgents(
        [FromQuery] string countryCode = "BD",
        [FromQuery] bool autoMatch = false,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var agents = await dapperRepo.QuerySpAsync<ExchangeAgentDto>(
                "sp_trans_GetSmartAgents",
                new { CountryCode = countryCode, AutoMatch = autoMatch ? 1 : 0 },
                cancellationToken);

            return Ok(agents);
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error loading agents.", Error = ex.Message });
        }
    }

    [HttpGet("agents/{agentCode}")]
    public async Task<IActionResult> GetAgentProfile(string agentCode, CancellationToken cancellationToken = default)
    {
        try
        {
            var agents = await dapperRepo.QuerySpAsync<ExchangeAgentDto>(
                "sp_trans_GetSmartAgents",
                new { CountryCode = "BD", AutoMatch = 0 },
                cancellationToken);

            var agent = agents.FirstOrDefault(a => a.AgentCode.Equals(agentCode, StringComparison.OrdinalIgnoreCase))
                        ?? agents.FirstOrDefault();

            if (agent != null) return Ok(agent);
            return NotFound(new { Message = $"Agent with code {agentCode} not found." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error fetching agent profile.", Error = ex.Message });
        }
    }

    [HttpPost("preview")]
    public async Task<IActionResult> PreviewFee([FromBody] FeePreviewRequest request, CancellationToken cancellationToken)
    {
        try
        {
            var country = string.IsNullOrWhiteSpace(request.CountryCode) ? "BD" : request.CountryCode.Trim().ToUpperInvariant();
            var rateRows = await dapperRepo.QuerySqlAsync<ExchangeRateDbRecord>(
                "SELECT TOP 1 RatePerUSD, CompanyFeePercent, AgentFeeFixedBDT, LocalCurrency FROM dbo.tbltrans_ExchangeRates WHERE CountryCode = @CountryCode",
                new { CountryCode = country },
                cancellationToken);

            var rate = rateRows.FirstOrDefault() ?? new ExchangeRateDbRecord(110.20m, 1.50m, 50.00m, "BDT");

            var grossBdt = request.AmountUSD * rate.RatePerUSD;
            var companyFeeBdt = Math.Round(grossBdt * (rate.CompanyFeePercent / 100.0m), 2);
            var totalFeesBdt = companyFeeBdt + rate.AgentFeeFixedBDT;
            var netPayoutBdt = grossBdt - totalFeesBdt;

            return Ok(new FeePreviewResponse(
                request.AmountUSD,
                rate.RatePerUSD,
                grossBdt,
                companyFeeBdt,
                rate.AgentFeeFixedBDT,
                totalFeesBdt,
                netPayoutBdt,
                rate.LocalCurrency
            ));
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Error calculating fee preview.", Error = ex.Message });
        }
    }

    [HttpPost("orders/withdraw")]
    public async Task<IActionResult> CreateWithdrawOrder(
        [FromBody] CreateWithdrawOrderRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        if (userId == Guid.Empty) return Unauthorized(new { Message = "Authentication token is required to create a withdrawal order." });
        if (request.AmountUSD <= 0) return BadRequest(new { Message = "Withdrawal amount must be greater than zero." });

        try
        {
            // Ensure wallet exists in database first
            await dapperRepo.QueryFirstSpAsync<ExchangeWalletDto>(
                "sp_trans_GetOrCreateExchangeWallet",
                new { UserId = userId },
                cancellationToken);

            var order = await dapperRepo.QueryFirstSpAsync<EscrowOrderDto>(
                "sp_trans_CreateEscrowWithdrawOrder",
                new
                {
                    CreatorUserId = userId,
                    AgentCode = request.AgentCode,
                    AmountUSD = request.AmountUSD,
                    PaymentMethod = request.PaymentMethod,
                    RecipientAccountNo = request.RecipientAccountNo,
                    RecipientAccountName = request.RecipientAccountName ?? "Creator"
                },
                cancellationToken);

            if (order != null) return Ok(order);

            return BadRequest(new { Message = "Could not create escrow order. Please check balance and agent code." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error creating order.", Error = ex.Message });
        }
    }

    [HttpGet("orders/my")]
    public async Task<IActionResult> GetMyOrders(CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        if (userId == Guid.Empty) return Unauthorized(new { Message = "Authentication token is required to view your orders." });
        try
        {
            var orders = await dapperRepo.QuerySpAsync<EscrowOrderDto>(
                "sp_trans_GetCreatorOrders",
                new { CreatorUserId = userId },
                cancellationToken);

            return Ok(orders);
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error loading orders.", Error = ex.Message });
        }
    }

    [HttpGet("orders/{orderId}/messages")]
    public async Task<IActionResult> GetOrderMessages(string orderId, CancellationToken cancellationToken)
    {
        try
        {
            var messages = await dapperRepo.QuerySpAsync<EscrowOrderMessageDto>(
                "sp_trans_GetEscrowOrderMessages",
                new { OrderId = orderId },
                cancellationToken);

            return Ok(messages);
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error loading messages.", Error = ex.Message });
        }
    }

    [HttpPost("orders/{orderId}/messages")]
    public async Task<IActionResult> SendOrderMessage(
        string orderId,
        [FromBody] SendOrderMessageRequest request,
        CancellationToken cancellationToken)
    {
        try
        {
            var msg = await dapperRepo.QueryFirstSpAsync<EscrowOrderMessageDto>(
                "sp_trans_AddEscrowOrderMessage",
                new
                {
                    OrderId = orderId,
                    SenderType = request.SenderType ?? "Me",
                    SenderName = request.SenderName ?? "Creator",
                    Message = request.Message
                },
                cancellationToken);

            if (msg != null) return Ok(msg);

            return BadRequest(new { Message = "Failed to record message." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error saving message.", Error = ex.Message });
        }
    }

    [HttpPost("orders/{orderId}/agent-paid")]
    public async Task<IActionResult> AgentSendPayment(
        string orderId,
        [FromBody] AgentSendPaymentRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        var isAdmin = await IsAdminAsync(cancellationToken);

        try
        {
            var orderInfo = (await dapperRepo.QuerySqlAsync<OrderAuthInfo>(
                "SELECT TOP 1 AgentId, AgentCode, Status FROM dbo.tbltrans_EscrowOrders WHERE OrderId = @OrderId",
                new { OrderId = orderId },
                cancellationToken)).FirstOrDefault();

            if (!isAdmin)
            {
                var roleClaim = User.FindFirstValue(ClaimTypes.Role) ?? User.FindFirstValue("role");
                var isAgentRole = User.IsInRole("Agent") || string.Equals(roleClaim, "Agent", StringComparison.OrdinalIgnoreCase);

                var agentRow = (await dapperRepo.QuerySqlAsync<AgentAuthInfo>(
                    "SELECT TOP 1 Id, AgentCode FROM dbo.tbltrans_ExchangeAgents WHERE UserId = @UserId AND IsActive = 1",
                    new { UserId = userId },
                    cancellationToken)).FirstOrDefault();

                if (agentRow == null && !isAgentRole)
                    return Forbid();

                if (orderInfo != null && agentRow != null
                    && orderInfo.AgentId != agentRow.Id
                    && !string.Equals(orderInfo.AgentCode, agentRow.AgentCode, StringComparison.OrdinalIgnoreCase))
                {
                    return Forbid();
                }

                if (agentRow == null && isAgentRole)
                {
                    var dbRole = (await dapperRepo.QuerySqlAsync<string>(
                        "SELECT TOP 1 Role FROM dbo.tbltrans_Users WHERE Id = @UserId",
                        new { UserId = userId },
                        cancellationToken)).FirstOrDefault();
                    if (!string.Equals(dbRole, "Agent", StringComparison.OrdinalIgnoreCase) && !string.Equals(dbRole, "Admin", StringComparison.OrdinalIgnoreCase))
                        return Forbid();
                }
            }

            if (orderInfo == null)
                return NotFound(new { Message = "Order not found." });

            var order = await dapperRepo.QueryFirstSpAsync<EscrowOrderDto>(
                "sp_trans_AgentSendPayment",
                new { OrderId = orderId, AgentTrxId = request.AgentTrxId },
                cancellationToken);

            if (order != null) return Ok(order);

            return BadRequest(new { Message = "Order not found or not in EscrowLocked status." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error executing payment update.", Error = ex.Message });
        }
    }

    [HttpPost("orders/{orderId}/confirm-receive")]
    public async Task<IActionResult> CreatorConfirmReceive(
        string orderId,
        CancellationToken cancellationToken)
    {
        var userId = GetUserId();
        if (userId == Guid.Empty) return Unauthorized(new { Message = "Authentication token is required to confirm receipt." });
        try
        {
            var order = await dapperRepo.QueryFirstSpAsync<EscrowOrderDto>(
                "sp_trans_CreatorConfirmReceive",
                new { OrderId = orderId, CreatorUserId = userId },
                cancellationToken);

            if (order != null) return Ok(order);

            return BadRequest(new { Message = "Could not confirm release. Check order status." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error confirming receipt.", Error = ex.Message });
        }
    }

    [HttpGet("admin/dashboard")]
    public async Task<IActionResult> GetAdminDashboard(CancellationToken cancellationToken)
    {
        if (!await IsAdminAsync(cancellationToken))
            return Forbid();

        try
        {
            var stats = await dapperRepo.QueryFirstSpAsync<AdminDashboardStatsDto>(
                "sp_trans_GetAdminExchangeDashboard",
                cancellationToken: cancellationToken);

            var rates = (await dapperRepo.QuerySqlAsync<ExchangeRateDbRecordFull>(
                "SELECT TOP 1 CompanyFeePercent, AgentFeeFixedBDT, ExchangeMarginPercent, IsAutoUpdate, RateSource FROM dbo.tbltrans_ExchangeRates WHERE CountryCode = 'BD'",
                cancellationToken: cancellationToken)).FirstOrDefault();

            var realCounts = (await dapperRepo.QuerySqlAsync<AdminRealCountsRow>(
                """
                SELECT
                    (SELECT COUNT(1) FROM dbo.tbltrans_EscrowOrders) AS TotalOrders,
                    (SELECT COUNT(1) FROM dbo.tbltrans_EscrowOrders WHERE Status IN ('EscrowLocked', 'AgentPaymentSent')) AS PendingOrders,
                    (SELECT COUNT(1) FROM dbo.tbltrans_EscrowOrders WHERE Status IN ('Disputed', 'Cancelled')) AS SuspiciousCount,
                    (SELECT COUNT(1) FROM dbo.tbltrans_ExchangeAgents WHERE IsActive = 1) AS ActiveAgents,
                    (SELECT COUNT(1) FROM dbo.tbltrans_ExchangeAgents WHERE IsActive = 0) AS PendingAgents,
                    ((SELECT COUNT(1) FROM dbo.tbltrans_Users WHERE IsDeactivated = 1)
                     + (SELECT COUNT(1) FROM dbo.tbltrans_ExchangeWallets WHERE IsActive = 0)) AS BlockedAccounts
                """,
                cancellationToken: cancellationToken)).FirstOrDefault();

            var suspiciousCount = realCounts?.SuspiciousCount ?? 0;
            var blockedCount = realCounts?.BlockedAccounts ?? 0;
            var riskLevel = suspiciousCount > 5 ? "High" : suspiciousCount > 0 ? "Elevated" : "Optimal";

            return Ok(new AdminExchangeDashboardDto(
                stats?.TotalTransactions ?? realCounts?.TotalOrders ?? 0,
                stats?.TotalVolumeUSD ?? 0.00m,
                stats?.TotalFeesEarnedBDT ?? 0.00m,
                stats?.ActiveAgentsCount ?? realCounts?.ActiveAgents ?? 0,
                rates?.CompanyFeePercent ?? 1.50m,
                rates?.AgentFeeFixedBDT ?? 50.00m,
                rates?.ExchangeMarginPercent ?? 0.80m,
                rates?.IsAutoUpdate ?? true,
                rates?.RateSource ?? "Real-time Market",
                suspiciousCount,
                blockedCount,
                riskLevel
            )
            {
                PendingOrdersCount = realCounts?.PendingOrders ?? 0,
                PendingAgentsCount = realCounts?.PendingAgents ?? 0
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error loading admin dashboard.", Error = ex.Message });
        }
    }

    [HttpPut("admin/rates")]
    public async Task<IActionResult> UpdateAdminRates([FromBody] UpdateExchangeRatesRequest request, CancellationToken cancellationToken)
    {
        if (!await IsAdminAsync(cancellationToken))
            return Forbid();

        var countryCode = string.IsNullOrWhiteSpace(request.CountryCode) ? "BD" : request.CountryCode.Trim().ToUpperInvariant();

        try
        {
            var existing = (await dapperRepo.QuerySqlAsync<ExchangeRateDetailDto>(
                "SELECT TOP 1 Id, CountryCode, CountryName, BaseCurrency, LocalCurrency, RatePerUSD, CompanyFeePercent, AgentFeeFixedBDT, ExchangeMarginPercent, MinWithdrawalUSD, MaxWithdrawalUSD, IsAutoUpdate, RateSource FROM dbo.tbltrans_ExchangeRates WHERE CountryCode = @CountryCode",
                new { CountryCode = countryCode },
                cancellationToken)).FirstOrDefault();

            if (existing == null)
            {
                await dapperRepo.ExecuteSqlAsync(
                    """
                    INSERT INTO dbo.tbltrans_ExchangeRates (
                        Id, CountryCode, CountryName, BaseCurrency, LocalCurrency, RatePerUSD,
                        CompanyFeePercent, AgentFeeFixedBDT, ExchangeMarginPercent, MinWithdrawalUSD, MaxWithdrawalUSD,
                        IsAutoUpdate, RateSource, SupportedMethodsJson, UpdatedAt
                    ) VALUES (
                        NEWID(), @CountryCode, @CountryName, 'USD', @LocalCurrency, @RatePerUSD,
                        @CompanyFeePercent, @AgentFeeFixedBDT, @ExchangeMarginPercent, @MinWithdrawalUSD, @MaxWithdrawalUSD,
                        @IsAutoUpdate, @RateSource, '["bKash", "Nagad", "Bank", "Rocket"]', SYSUTCDATETIME()
                    )
                    """,
                    new
                    {
                        CountryCode = countryCode,
                        CountryName = request.CountryName ?? (countryCode == "BD" ? "Bangladesh" : countryCode),
                        LocalCurrency = request.LocalCurrency ?? "BDT",
                        RatePerUSD = request.RatePerUSD ?? 110.20m,
                        CompanyFeePercent = request.CompanyFeePercent ?? 1.50m,
                        AgentFeeFixedBDT = request.AgentFeeFixedBDT ?? 50.00m,
                        ExchangeMarginPercent = request.ExchangeMarginPercent ?? 0.80m,
                        MinWithdrawalUSD = request.MinWithdrawalUSD ?? 5.00m,
                        MaxWithdrawalUSD = request.MaxWithdrawalUSD ?? 5000.00m,
                        IsAutoUpdate = request.IsAutoUpdate ?? true,
                        RateSource = request.RateSource ?? "Admin Override"
                    },
                    cancellationToken);
            }
            else
            {
                await dapperRepo.ExecuteSqlAsync(
                    """
                    UPDATE dbo.tbltrans_ExchangeRates
                    SET RatePerUSD = @RatePerUSD,
                        CompanyFeePercent = @CompanyFeePercent,
                        AgentFeeFixedBDT = @AgentFeeFixedBDT,
                        ExchangeMarginPercent = @ExchangeMarginPercent,
                        MinWithdrawalUSD = @MinWithdrawalUSD,
                        MaxWithdrawalUSD = @MaxWithdrawalUSD,
                        IsAutoUpdate = @IsAutoUpdate,
                        RateSource = @RateSource,
                        UpdatedAt = SYSUTCDATETIME()
                    WHERE CountryCode = @CountryCode
                    """,
                    new
                    {
                        CountryCode = countryCode,
                        RatePerUSD = request.RatePerUSD ?? existing.RatePerUSD,
                        CompanyFeePercent = request.CompanyFeePercent ?? existing.CompanyFeePercent,
                        AgentFeeFixedBDT = request.AgentFeeFixedBDT ?? existing.AgentFeeFixedBDT,
                        ExchangeMarginPercent = request.ExchangeMarginPercent ?? existing.ExchangeMarginPercent,
                        MinWithdrawalUSD = request.MinWithdrawalUSD ?? existing.MinWithdrawalUSD,
                        MaxWithdrawalUSD = request.MaxWithdrawalUSD ?? existing.MaxWithdrawalUSD,
                        IsAutoUpdate = request.IsAutoUpdate ?? existing.IsAutoUpdate,
                        RateSource = string.IsNullOrWhiteSpace(request.RateSource) ? existing.RateSource : request.RateSource.Trim()
                    },
                    cancellationToken);
            }

            var updated = (await dapperRepo.QuerySqlAsync<ExchangeRateDetailDto>(
                "SELECT TOP 1 Id, CountryCode, CountryName, BaseCurrency, LocalCurrency, RatePerUSD, CompanyFeePercent, AgentFeeFixedBDT, ExchangeMarginPercent, MinWithdrawalUSD, MaxWithdrawalUSD, IsAutoUpdate, RateSource FROM dbo.tbltrans_ExchangeRates WHERE CountryCode = @CountryCode",
                new { CountryCode = countryCode },
                cancellationToken)).FirstOrDefault();

            return Ok(updated);
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error updating exchange rates.", Error = ex.Message });
        }
    }

    [HttpPost("agents/apply")]
    public async Task<IActionResult> ApplyAsAgent([FromBody] ApplyExchangeAgentRequest request, CancellationToken cancellationToken)
    {
        var userId = GetUserId();

        try
        {
            var existing = (await dapperRepo.QuerySqlAsync<ExchangeAgentDto>(
                "SELECT TOP 1 * FROM dbo.tbltrans_ExchangeAgents WHERE UserId = @UserId",
                new { UserId = userId },
                cancellationToken)).FirstOrDefault();

            if (existing != null)
            {
                return Conflict(new { Message = "An agent application or profile already exists for this user.", Agent = existing });
            }

            var userDisplayName = (await dapperRepo.QuerySqlAsync<string>(
                "SELECT TOP 1 DisplayName FROM dbo.tbltrans_Users WHERE Id = @UserId",
                new { UserId = userId },
                cancellationToken)).FirstOrDefault();

            var countryCode = string.IsNullOrWhiteSpace(request.CountryCode) ? "BD" : request.CountryCode.Trim().ToUpperInvariant();
            var agentCode = $"AG-{countryCode}-{Guid.NewGuid().ToString("N")[..4].ToUpperInvariant()}";
            var displayName = !string.IsNullOrWhiteSpace(request.DisplayName)
                ? request.DisplayName.Trim()
                : (userDisplayName ?? "P2P Agent");
            var supportedMethodsJson = request.SupportedMethods is { Count: > 0 }
                ? System.Text.Json.JsonSerializer.Serialize(request.SupportedMethods)
                : "[\"bKash\",\"Nagad\",\"Bank\"]";

            await dapperRepo.ExecuteSqlAsync(
                """
                INSERT INTO dbo.tbltrans_ExchangeAgents (
                    Id, UserId, AgentCode, DisplayName, CountryCode, Currency, Tier,
                    Rating, ReviewCount, TotalOrders, SuccessRate, AvgResponseTime,
                    AvailableLiquidityBDT, SupportedMethodsJson, MinTradeLimitBDT, MaxTradeLimitBDT,
                    PricePerUsdtBDT, IsOnline, IsActive, CreatedAt
                ) VALUES (
                    NEWID(), @UserId, @AgentCode, @DisplayName, @CountryCode, @Currency, 'Pending Verification',
                    5.00, 0, 0, 100.00, @AvgResponseTime,
                    @AvailableLiquidityBDT, @SupportedMethodsJson, @MinTradeLimitBDT, @MaxTradeLimitBDT,
                    @PricePerUsdtBDT, 0, 0, SYSUTCDATETIME()
                )
                """,
                new
                {
                    UserId = userId,
                    AgentCode = agentCode,
                    DisplayName = displayName,
                    CountryCode = countryCode,
                    Currency = string.IsNullOrWhiteSpace(request.Currency) ? "BDT" : request.Currency.Trim().ToUpperInvariant(),
                    AvgResponseTime = string.IsNullOrWhiteSpace(request.AvgResponseTime) ? "5-10 min" : request.AvgResponseTime.Trim(),
                    AvailableLiquidityBDT = Math.Max(0m, request.AvailableLiquidityBDT),
                    SupportedMethodsJson = supportedMethodsJson,
                    MinTradeLimitBDT = Math.Max(100m, request.MinTradeLimitBDT),
                    MaxTradeLimitBDT = Math.Max(500m, request.MaxTradeLimitBDT),
                    PricePerUsdtBDT = request.PricePerUsdtBDT > 0 ? request.PricePerUsdtBDT : 120.00m
                },
                cancellationToken);

            var created = (await dapperRepo.QuerySqlAsync<ExchangeAgentDto>(
                "SELECT TOP 1 * FROM dbo.tbltrans_ExchangeAgents WHERE AgentCode = @AgentCode",
                new { AgentCode = agentCode },
                cancellationToken)).FirstOrDefault();

            return Ok(created);
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error submitting agent application.", Error = ex.Message });
        }
    }

    [HttpPost("admin/agents/{agentCode}/verify")]
    public async Task<IActionResult> VerifyAgent(
        string agentCode,
        [FromBody] VerifyExchangeAgentRequest? request = null,
        CancellationToken cancellationToken = default)
    {
        if (!await IsAdminAsync(cancellationToken))
            return Forbid();

        try
        {
            var agent = (await dapperRepo.QuerySqlAsync<ExchangeAgentDto>(
                "SELECT TOP 1 * FROM dbo.tbltrans_ExchangeAgents WHERE AgentCode = @AgentCode",
                new { AgentCode = agentCode },
                cancellationToken)).FirstOrDefault();

            if (agent == null)
                return NotFound(new { Message = $"Agent '{agentCode}' was not found." });

            var approve = request?.Approve ?? true;
            var tier = !string.IsNullOrWhiteSpace(request?.Tier)
                ? request.Tier.Trim()
                : (approve ? "Verified Pro" : "Suspended");

            await dapperRepo.ExecuteSqlAsync(
                """
                UPDATE dbo.tbltrans_ExchangeAgents
                SET IsActive = @IsActive,
                    IsOnline = @IsOnline,
                    Tier = @Tier
                WHERE AgentCode = @AgentCode
                """,
                new
                {
                    AgentCode = agent.AgentCode,
                    IsActive = approve ? 1 : 0,
                    IsOnline = approve ? 1 : 0,
                    Tier = tier
                },
                cancellationToken);

            var updated = (await dapperRepo.QuerySqlAsync<ExchangeAgentDto>(
                "SELECT TOP 1 * FROM dbo.tbltrans_ExchangeAgents WHERE AgentCode = @AgentCode",
                new { AgentCode = agent.AgentCode },
                cancellationToken)).FirstOrDefault();

            return Ok(updated);
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { Message = "Database error verifying agent.", Error = ex.Message });
        }
    }

    private async Task<bool> IsAdminAsync(CancellationToken ct)
    {
        if (User.IsInRole("Admin")) return true;
        var roleClaim = User.FindFirstValue(ClaimTypes.Role) ?? User.FindFirstValue("role");
        if (string.Equals(roleClaim, "Admin", StringComparison.OrdinalIgnoreCase)) return true;

        var userId = GetUserId();
        var dbRole = (await dapperRepo.QuerySqlAsync<string>(
            "SELECT TOP 1 Role FROM dbo.tbltrans_Users WHERE Id = @UserId",
            new { UserId = userId },
            ct)).FirstOrDefault();

        return string.Equals(dbRole, "Admin", StringComparison.OrdinalIgnoreCase);
    }
}

public sealed class ExchangeRateDbRecord
{
    public decimal RatePerUSD { get; set; }
    public decimal CompanyFeePercent { get; set; }
    public decimal AgentFeeFixedBDT { get; set; }
    public string LocalCurrency { get; set; } = "BDT";

    public ExchangeRateDbRecord() { }
    public ExchangeRateDbRecord(decimal rate, decimal compFee, decimal agentFee, string curr)
    {
        RatePerUSD = rate;
        CompanyFeePercent = compFee;
        AgentFeeFixedBDT = agentFee;
        LocalCurrency = curr;
    }
}

public sealed class ExchangeRateDbRecordFull
{
    public decimal CompanyFeePercent { get; set; }
    public decimal AgentFeeFixedBDT { get; set; }
    public decimal ExchangeMarginPercent { get; set; }
    public bool IsAutoUpdate { get; set; }
    public string RateSource { get; set; } = "Real-time Market";
}

public sealed class AdminDashboardStatsDto
{
    public int TotalTransactions { get; set; }
    public decimal TotalVolumeUSD { get; set; }
    public decimal TotalFeesEarnedBDT { get; set; }
    public int ActiveAgentsCount { get; set; }
}

public sealed class ExchangeWalletDto
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public string ExchangeId { get; set; } = "EX-9KDBP2";
    public decimal TotalBalance { get; set; }
    public decimal AvailableBalance { get; set; }
    public decimal PendingBalance { get; set; }
    public decimal RewardBalance { get; set; }
    public decimal LifetimeEarnings { get; set; }
    public string Currency { get; set; } = "USD";
    public string VerificationLevel { get; set; } = "Level 2";
    public bool IsActive { get; set; }
    public DateTimeOffset CreatedAt { get; set; }
    public DateTimeOffset UpdatedAt { get; set; }
}

public sealed class ExchangeAgentDto
{
    public Guid Id { get; set; }
    public Guid? UserId { get; set; }
    public string AgentCode { get; set; } = "";
    public string DisplayName { get; set; } = "";
    public string CountryCode { get; set; } = "BD";
    public string Currency { get; set; } = "BDT";
    public string Tier { get; set; } = "Verified Elite";
    public decimal Rating { get; set; } = 5.0m;
    public int ReviewCount { get; set; } = 0;
    public int TotalOrders { get; set; } = 0;
    public decimal SuccessRate { get; set; } = 100.0m;
    public string AvgResponseTime { get; set; } = "2-5 min";
    public decimal AvailableLiquidityBDT { get; set; }
    public string? SupportedMethodsJson { get; set; }
    public decimal MinTradeLimitBDT { get; set; }
    public decimal MaxTradeLimitBDT { get; set; }
    public decimal PricePerUsdtBDT { get; set; }
    public bool IsOnline { get; set; }
    public bool IsActive { get; set; }
    public DateTimeOffset CreatedAt { get; set; }

    public string[] SupportedMethods
    {
        get
        {
            if (string.IsNullOrWhiteSpace(SupportedMethodsJson)) return ["bKash", "Nagad", "Bank"];
            try
            {
                return System.Text.Json.JsonSerializer.Deserialize<string[]>(SupportedMethodsJson) ?? ["bKash", "Nagad", "Bank"];
            }
            catch
            {
                return ["bKash", "Nagad", "Bank"];
            }
        }
    }
}

public record FeePreviewRequest(decimal AmountUSD, string CountryCode = "BD");

public record FeePreviewResponse(
    decimal AmountUSD,
    decimal RatePerUSD,
    decimal GrossAmountBDT,
    decimal CompanyFeeBDT,
    decimal AgentFeeBDT,
    decimal TotalFeesBDT,
    decimal NetPayoutBDT,
    string Currency
);

public record CreateWithdrawOrderRequest(
    decimal AmountUSD,
    string AgentCode,
    string PaymentMethod,
    string RecipientAccountNo,
    string? RecipientAccountName
);

public sealed class EscrowOrderDto
{
    public Guid Id { get; set; }
    public string OrderId { get; set; } = "";
    public Guid CreatorUserId { get; set; }
    public string CreatorExchangeId { get; set; } = "";
    public Guid? AgentId { get; set; }
    public string AgentCode { get; set; } = "";
    public string OrderType { get; set; } = "Withdraw";
    public decimal AmountUSD { get; set; }
    public decimal ExchangeRate { get; set; }
    public decimal GrossAmountBDT { get; set; }
    public decimal CompanyFeeBDT { get; set; }
    public decimal AgentFeeBDT { get; set; }
    public decimal TotalFeesBDT { get; set; }
    public decimal NetPayoutBDT { get; set; }
    public string PaymentMethod { get; set; } = "bKash";
    public string RecipientAccountNo { get; set; } = "";
    public string? RecipientAccountName { get; set; }
    public string? AgentTrxId { get; set; }
    public string Status { get; set; } = "EscrowLocked";
    public DateTimeOffset EscrowLockedAt { get; set; }
    public DateTimeOffset? AgentSentAt { get; set; }
    public DateTimeOffset? CreatorConfirmedAt { get; set; }
    public DateTimeOffset? CompletedAt { get; set; }
    public string? DisputeReason { get; set; }
}

public sealed class EscrowOrderMessageDto
{
    public Guid Id { get; set; }
    public string OrderId { get; set; } = "";
    public string SenderType { get; set; } = "Me";
    public string SenderName { get; set; } = "";
    public string Message { get; set; } = "";
    public string? AttachmentUrl { get; set; }
    public DateTimeOffset SentAt { get; set; }
}

public record SendOrderMessageRequest(
    string Message,
    string? SenderType,
    string? SenderName
);

public record AgentSendPaymentRequest(string AgentTrxId);

public record AdminExchangeDashboardDto(
    int TotalTransactions,
    decimal TotalVolumeUSD,
    decimal TotalFeesEarnedBDT,
    int ActiveAgentsCount,
    decimal CompanyProcessingFeePercent,
    decimal AgentFeeFixedBDT,
    decimal ExchangeRateMarginPercent,
    bool AutoRateUpdate,
    string RateSource,
    int SuspiciousActivityCount,
    int BlockedAccountsCount,
    string RiskLevel
)
{
    public int PendingOrdersCount { get; init; }
    public int PendingAgentsCount { get; init; }
}

public sealed class OrderAuthInfo
{
    public Guid AgentId { get; set; }
    public string AgentCode { get; set; } = "";
    public string Status { get; set; } = "";
}

public sealed class AgentAuthInfo
{
    public Guid Id { get; set; }
    public string AgentCode { get; set; } = "";
}

public sealed class AdminRealCountsRow
{
    public int TotalOrders { get; set; }
    public int PendingOrders { get; set; }
    public int SuspiciousCount { get; set; }
    public int ActiveAgents { get; set; }
    public int PendingAgents { get; set; }
    public int BlockedAccounts { get; set; }
}

public sealed class ExchangeRateDetailDto
{
    public Guid Id { get; set; }
    public string CountryCode { get; set; } = "BD";
    public string CountryName { get; set; } = "Bangladesh";
    public string BaseCurrency { get; set; } = "USD";
    public string LocalCurrency { get; set; } = "BDT";
    public decimal RatePerUSD { get; set; }
    public decimal CompanyFeePercent { get; set; }
    public decimal AgentFeeFixedBDT { get; set; }
    public decimal ExchangeMarginPercent { get; set; }
    public decimal MinWithdrawalUSD { get; set; }
    public decimal MaxWithdrawalUSD { get; set; }
    public bool IsAutoUpdate { get; set; }
    public string RateSource { get; set; } = "";
}

public record UpdateExchangeRatesRequest(
    string? CountryCode = "BD",
    string? CountryName = null,
    string? LocalCurrency = null,
    decimal? RatePerUSD = null,
    decimal? CompanyFeePercent = null,
    decimal? AgentFeeFixedBDT = null,
    decimal? ExchangeMarginPercent = null,
    decimal? MinWithdrawalUSD = null,
    decimal? MaxWithdrawalUSD = null,
    bool? IsAutoUpdate = null,
    string? RateSource = null
);

public record ApplyExchangeAgentRequest(
    string? DisplayName = null,
    string? CountryCode = "BD",
    string? Currency = "BDT",
    decimal AvailableLiquidityBDT = 50000m,
    decimal MinTradeLimitBDT = 500m,
    decimal MaxTradeLimitBDT = 100000m,
    decimal PricePerUsdtBDT = 123.00m,
    string? AvgResponseTime = "5-10 min",
    List<string>? SupportedMethods = null
);

public record VerifyExchangeAgentRequest(bool Approve = true, string? Tier = null);

public record EscrowTopUpRequest(decimal AmountUsd, string? PaymentMethod = "Card");
public record EscrowWithdrawRequest(decimal AmountUsd, string? PayoutMethod = "Bkash", string? AccountNumber = null);


