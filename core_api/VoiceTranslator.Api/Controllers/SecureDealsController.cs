using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Services;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/deals")]
public sealed class SecureDealsController(
    IApplicationDbContext dbContext,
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

    [HttpGet("my")]
    public async Task<IActionResult> GetMyDeals(CancellationToken ct = default)
    {
        var userId = GetUserId();

        var deals = await dbContext.SecureDeals
            .AsNoTracking()
            .Where(d => d.CreatorUserId == userId || d.BuyerUserId == userId || d.SellerUserId == userId)
            .OrderByDescending(d => d.CreatedAt)
            .ToListAsync(ct);

        var dealIds = deals.Select(d => d.Id).ToList();

        var transactions = await dbContext.DealTransactions
            .AsNoTracking()
            .Where(t => t.UserId == userId || dealIds.Contains(t.DealId))
            .OrderByDescending(t => t.CreatedAt)
            .Take(100)
            .ToListAsync(ct);

        var proposals = await dbContext.DealProposals
            .AsNoTracking()
            .Where(p => p.AuthorUserId == userId || (p.DealId.HasValue && dealIds.Contains(p.DealId.Value)))
            .OrderByDescending(p => p.CreatedAt)
            .Take(100)
            .ToListAsync(ct);

        return Ok(new
        {
            deals = deals.Select(ToDealDto),
            transactions = transactions.Select(ToTxDto),
            proposals = proposals.Select(ToProposalDto)
        });
    }

    [HttpPost]
    public async Task<IActionResult> CreateDeal([FromBody] CreateSecureDealRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Title) || request.Amount <= 0)
            return BadRequest(new { message = "Valid title and positive amount are required." });

        var userId = GetUserId();
        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user is null) return Unauthorized();

        var role = string.Equals(request.UserRole, "seller", StringComparison.OrdinalIgnoreCase)
            ? "seller"
            : "buyer";

        var dealCode = await GenerateUniqueDealCodeAsync(ct);
        var currency = string.IsNullOrWhiteSpace(request.Currency) ? "BDT" : request.Currency.Trim().ToUpperInvariant();
        var deadline = request.Deadline ?? DateTimeOffset.UtcNow.AddDays(Math.Max(1, request.DeadlineDays ?? 7));

        var deal = new SecureDeal
        {
            Id = Guid.NewGuid(),
            DealCode = dealCode,
            CreatorUserId = userId,
            BuyerUserId = role == "buyer" ? userId : request.CounterpartyUserId,
            SellerUserId = role == "seller" ? userId : request.CounterpartyUserId,
            Title = request.Title.Trim(),
            Description = request.Description?.Trim() ?? string.Empty,
            Category = string.IsNullOrWhiteSpace(request.Category) ? "General" : request.Category.Trim(),
            UserRole = role,
            CounterpartyName = string.IsNullOrWhiteSpace(request.CounterpartyName) ? "Pending Counterparty" : request.CounterpartyName.Trim(),
            CounterpartyAvatar = request.CounterpartyAvatar,
            Amount = request.Amount,
            Currency = currency,
            Status = "created",
            Deadline = deadline,
            CreatedAt = DateTimeOffset.UtcNow,
            UpdatedAt = DateTimeOffset.UtcNow
        };

        var tx = new DealTransaction
        {
            Id = Guid.NewGuid(),
            DealId = deal.Id,
            UserId = userId,
            Title = $"Deal created: {deal.Title}",
            Amount = deal.Amount,
            Currency = deal.Currency,
            Type = "deal_created",
            Status = "Completed",
            ReferenceId = deal.DealCode,
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.SecureDeals.Add(deal);
        dbContext.DealTransactions.Add(tx);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new
        {
            deal = ToDealDto(deal),
            transaction = ToTxDto(tx)
        });
    }

    [HttpPost("connect/{dealCode}")]
    public async Task<IActionResult> ConnectByDealCode(string dealCode, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(dealCode))
            return BadRequest(new { message = "Deal code is required." });

        var normalizedCode = dealCode.Trim().ToUpperInvariant();
        var deal = await dbContext.SecureDeals.FirstOrDefaultAsync(d => d.DealCode == normalizedCode, ct);
        if (deal is null)
            return NotFound(new { message = $"Deal with code '{normalizedCode}' was not found." });

        var userId = GetUserId();
        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user is null) return Unauthorized();

        if (deal.BuyerUserId == userId || deal.SellerUserId == userId)
        {
            return Ok(new { deal = ToDealDto(deal), alreadyConnected = true });
        }

        if (deal.BuyerUserId is null && deal.SellerUserId != userId)
        {
            deal.BuyerUserId = userId;
        }
        else if (deal.SellerUserId is null && deal.BuyerUserId != userId)
        {
            deal.SellerUserId = userId;
        }
        else
        {
            return BadRequest(new { message = "This deal already has both buyer and seller assigned." });
        }

        if (string.IsNullOrWhiteSpace(deal.CounterpartyName) || deal.CounterpartyName == "Pending Counterparty")
        {
            deal.CounterpartyName = user.DisplayName;
            deal.CounterpartyAvatar ??= user.AvatarUrl;
        }
        deal.UpdatedAt = DateTimeOffset.UtcNow;

        var tx = new DealTransaction
        {
            Id = Guid.NewGuid(),
            DealId = deal.Id,
            UserId = userId,
            Title = $"{user.DisplayName} connected to deal {deal.DealCode}",
            Amount = deal.Amount,
            Currency = deal.Currency,
            Type = "counterparty_connected",
            Status = "Completed",
            ReferenceId = deal.DealCode,
            CreatedAt = DateTimeOffset.UtcNow
        };
        dbContext.DealTransactions.Add(tx);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { deal = ToDealDto(deal), transaction = ToTxDto(tx) });
    }

    [HttpPost("{id:guid}/fund")]
    public async Task<IActionResult> FundDeal(Guid id, [FromBody] FundDealRequest? request = null, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var deal = await dbContext.SecureDeals.FirstOrDefaultAsync(d => d.Id == id, ct);
        if (deal is null) return NotFound(new { message = "Deal not found." });

        if (!IsParticipant(deal, userId)) return Forbid();
        if (deal.BuyerUserId.HasValue && deal.BuyerUserId.Value != userId)
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "Only the buyer can fund escrow." });
        if (!string.Equals(deal.Status, "created", StringComparison.OrdinalIgnoreCase))
            return BadRequest(new { message = $"Deal cannot be funded from status '{deal.Status}'." });

        deal.BuyerUserId ??= userId;
        var amountUsd = await ConvertToUsdAsync(deal.Amount, deal.Currency, ct);
        var paymentMethod = string.IsNullOrWhiteSpace(request?.PaymentMethod) ? "Wallet" : request.PaymentMethod.Trim();
        var useWallet = paymentMethod.Equals("Wallet", StringComparison.OrdinalIgnoreCase)
                        || paymentMethod.Equals("EscrowWallet", StringComparison.OrdinalIgnoreCase);

        using (await securityManager.AcquireUserLockAsync(userId, ct))
        {
            await dapperRepo.QueryFirstSpAsync<ExchangeWalletDto>(
                "sp_trans_GetOrCreateExchangeWallet",
                new { UserId = userId },
                ct);

            if (useWallet)
            {
                var affected = await dapperRepo.ExecuteSqlAsync(
                    """
                    UPDATE dbo.tbltrans_ExchangeWallets
                    SET AvailableBalance = AvailableBalance - @AmountUsd,
                        PendingBalance = PendingBalance + @AmountUsd,
                        UpdatedAt = SYSUTCDATETIME()
                    WHERE UserId = @UserId AND AvailableBalance >= @AmountUsd
                    """,
                    new { AmountUsd = amountUsd, UserId = userId },
                    ct);

                if (affected == 0)
                {
                    return BadRequest(new
                    {
                        message = "Insufficient available balance in escrow wallet to fund this deal.",
                        requiredUsd = amountUsd
                    });
                }
            }
            else
            {
                await dapperRepo.ExecuteSqlAsync(
                    """
                    UPDATE dbo.tbltrans_ExchangeWallets
                    SET TotalBalance = TotalBalance + @AmountUsd,
                        PendingBalance = PendingBalance + @AmountUsd,
                        UpdatedAt = SYSUTCDATETIME()
                    WHERE UserId = @UserId
                    """,
                    new { AmountUsd = amountUsd, UserId = userId },
                    ct);
            }
        }

        deal.Status = "escrowFunded";
        deal.UpdatedAt = DateTimeOffset.UtcNow;

        var tx = new DealTransaction
        {
            Id = Guid.NewGuid(),
            DealId = deal.Id,
            UserId = userId,
            Title = $"Escrow funded ({paymentMethod}) for {deal.DealCode}",
            Amount = deal.Amount,
            Currency = deal.Currency,
            Type = "escrow_lock",
            Status = "Completed",
            ReferenceId = request?.ReferenceId ?? $"ESC-{Guid.NewGuid().ToString("N")[..8].ToUpperInvariant()}",
            CreatedAt = DateTimeOffset.UtcNow
        };
        dbContext.DealTransactions.Add(tx);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { deal = ToDealDto(deal), transaction = ToTxDto(tx) });
    }

    [HttpPost("{id:guid}/start")]
    public async Task<IActionResult> StartDeal(Guid id, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var deal = await dbContext.SecureDeals.FirstOrDefaultAsync(d => d.Id == id, ct);
        if (deal is null) return NotFound(new { message = "Deal not found." });

        if (!IsParticipant(deal, userId)) return Forbid();
        if (deal.SellerUserId.HasValue && deal.SellerUserId.Value != userId && deal.CreatorUserId != userId)
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "Only the seller or deal creator can start work." });
        if (!string.Equals(deal.Status, "escrowFunded", StringComparison.OrdinalIgnoreCase))
            return BadRequest(new { message = $"Deal must be 'escrowFunded' before starting (current: '{deal.Status}')." });

        deal.Status = "inProgress";
        deal.UpdatedAt = DateTimeOffset.UtcNow;

        var tx = new DealTransaction
        {
            Id = Guid.NewGuid(),
            DealId = deal.Id,
            UserId = userId,
            Title = $"Work started on {deal.DealCode}",
            Amount = deal.Amount,
            Currency = deal.Currency,
            Type = "work_started",
            Status = "Completed",
            ReferenceId = deal.DealCode,
            CreatedAt = DateTimeOffset.UtcNow
        };
        dbContext.DealTransactions.Add(tx);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { deal = ToDealDto(deal), transaction = ToTxDto(tx) });
    }

    [HttpPost("{id:guid}/deliver")]
    public async Task<IActionResult> DeliverDeal(Guid id, [FromBody] DeliverDealRequest? request = null, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var deal = await dbContext.SecureDeals.FirstOrDefaultAsync(d => d.Id == id, ct);
        if (deal is null) return NotFound(new { message = "Deal not found." });

        if (!IsParticipant(deal, userId)) return Forbid();
        if (deal.SellerUserId.HasValue && deal.SellerUserId.Value != userId && deal.CreatorUserId != userId)
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "Only the seller can mark delivery." });
        if (!string.Equals(deal.Status, "inProgress", StringComparison.OrdinalIgnoreCase)
            && !string.Equals(deal.Status, "escrowFunded", StringComparison.OrdinalIgnoreCase))
        {
            return BadRequest(new { message = $"Deal cannot be delivered from status '{deal.Status}'." });
        }

        deal.Status = "delivered";
        if (!string.IsNullOrWhiteSpace(request?.DeliveryProofUrl))
            deal.DeliveryProofUrl = request.DeliveryProofUrl.Trim();
        if (!string.IsNullOrWhiteSpace(request?.DeliveryNotes))
            deal.DeliveryNotes = request.DeliveryNotes.Trim();
        deal.UpdatedAt = DateTimeOffset.UtcNow;

        var tx = new DealTransaction
        {
            Id = Guid.NewGuid(),
            DealId = deal.Id,
            UserId = userId,
            Title = $"Delivery submitted for {deal.DealCode}",
            Amount = deal.Amount,
            Currency = deal.Currency,
            Type = "work_delivered",
            Status = "Completed",
            ReferenceId = deal.DealCode,
            CreatedAt = DateTimeOffset.UtcNow
        };
        dbContext.DealTransactions.Add(tx);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { deal = ToDealDto(deal), transaction = ToTxDto(tx) });
    }

    [HttpPost("{id:guid}/release")]
    public async Task<IActionResult> ReleaseDeal(Guid id, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var deal = await dbContext.SecureDeals.FirstOrDefaultAsync(d => d.Id == id, ct);
        if (deal is null) return NotFound(new { message = "Deal not found." });

        if (!IsParticipant(deal, userId)) return Forbid();
        if (deal.BuyerUserId.HasValue && deal.BuyerUserId.Value != userId)
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "Only the buyer can release escrow funds." });
        if (!string.Equals(deal.Status, "delivered", StringComparison.OrdinalIgnoreCase)
            && !string.Equals(deal.Status, "inProgress", StringComparison.OrdinalIgnoreCase)
            && !string.Equals(deal.Status, "escrowFunded", StringComparison.OrdinalIgnoreCase))
        {
            return BadRequest(new { message = $"Escrow cannot be released from status '{deal.Status}'." });
        }

        var amountUsd = await ConvertToUsdAsync(deal.Amount, deal.Currency, ct);
        var buyerId = deal.BuyerUserId ?? userId;

        using (await securityManager.AcquireUserLockAsync(buyerId, ct))
        {
            await dapperRepo.ExecuteSqlAsync(
                """
                UPDATE dbo.tbltrans_ExchangeWallets
                SET TotalBalance = CASE WHEN TotalBalance >= @AmountUsd THEN TotalBalance - @AmountUsd ELSE 0 END,
                    PendingBalance = CASE WHEN PendingBalance >= @AmountUsd THEN PendingBalance - @AmountUsd ELSE 0 END,
                    UpdatedAt = SYSUTCDATETIME()
                WHERE UserId = @UserId
                """,
                new { AmountUsd = amountUsd, UserId = buyerId },
                ct);
        }

        if (deal.SellerUserId.HasValue && deal.SellerUserId.Value != Guid.Empty)
        {
            var sellerId = deal.SellerUserId.Value;
            using (await securityManager.AcquireUserLockAsync(sellerId, ct))
            {
                await dapperRepo.QueryFirstSpAsync<ExchangeWalletDto>(
                    "sp_trans_GetOrCreateExchangeWallet",
                    new { UserId = sellerId },
                    ct);

                await dapperRepo.ExecuteSqlAsync(
                    """
                    UPDATE dbo.tbltrans_ExchangeWallets
                    SET TotalBalance = TotalBalance + @AmountUsd,
                        AvailableBalance = AvailableBalance + @AmountUsd,
                        LifetimeEarnings = LifetimeEarnings + @AmountUsd,
                        UpdatedAt = SYSUTCDATETIME()
                    WHERE UserId = @UserId
                    """,
                    new { AmountUsd = amountUsd, UserId = sellerId },
                    ct);
            }
        }

        deal.Status = "completed";
        deal.UpdatedAt = DateTimeOffset.UtcNow;

        var tx = new DealTransaction
        {
            Id = Guid.NewGuid(),
            DealId = deal.Id,
            UserId = userId,
            Title = $"Escrow payment released for {deal.DealCode}",
            Amount = deal.Amount,
            Currency = deal.Currency,
            Type = "payment_released",
            Status = "Completed",
            ReferenceId = deal.DealCode,
            CreatedAt = DateTimeOffset.UtcNow
        };
        dbContext.DealTransactions.Add(tx);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { deal = ToDealDto(deal), transaction = ToTxDto(tx) });
    }

    [HttpPost("{id:guid}/dispute")]
    public async Task<IActionResult> DisputeDeal(Guid id, [FromBody] DisputeDealRequest? request = null, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var deal = await dbContext.SecureDeals.FirstOrDefaultAsync(d => d.Id == id, ct);
        if (deal is null) return NotFound(new { message = "Deal not found." });

        if (!IsParticipant(deal, userId)) return Forbid();
        if (string.Equals(deal.Status, "completed", StringComparison.OrdinalIgnoreCase)
            || string.Equals(deal.Status, "cancelled", StringComparison.OrdinalIgnoreCase)
            || string.Equals(deal.Status, "disputed", StringComparison.OrdinalIgnoreCase))
        {
            return BadRequest(new { message = $"Deal cannot be disputed from status '{deal.Status}'." });
        }

        var reason = string.IsNullOrWhiteSpace(request?.Reason) ? "Dispute opened by participant." : request.Reason.Trim();
        deal.Status = "disputed";
        deal.DisputeReason = reason;
        deal.UpdatedAt = DateTimeOffset.UtcNow;

        var tx = new DealTransaction
        {
            Id = Guid.NewGuid(),
            DealId = deal.Id,
            UserId = userId,
            Title = $"Dispute opened for {deal.DealCode}: {reason}",
            Amount = deal.Amount,
            Currency = deal.Currency,
            Type = "dispute_opened",
            Status = "Pending",
            ReferenceId = deal.DealCode,
            CreatedAt = DateTimeOffset.UtcNow
        };
        dbContext.DealTransactions.Add(tx);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new { deal = ToDealDto(deal), transaction = ToTxDto(tx) });
    }

    [HttpGet("gigs")]
    public async Task<IActionResult> GetGigs(
        [FromQuery] string? category = null,
        [FromQuery] string? status = null,
        [FromQuery] string? search = null,
        CancellationToken ct = default)
    {
        var query = dbContext.DealProposals.AsNoTracking().AsQueryable();

        if (!string.IsNullOrWhiteSpace(category) && !category.Equals("All", StringComparison.OrdinalIgnoreCase))
        {
            var cat = category.Trim().ToLowerInvariant();
            query = query.Where(p => p.Category.ToLower().Contains(cat));
        }

        if (!string.IsNullOrWhiteSpace(status))
        {
            var st = status.Trim().ToLowerInvariant();
            query = query.Where(p => p.Status.ToLower() == st);
        }

        if (!string.IsNullOrWhiteSpace(search))
        {
            var q = search.Trim().ToLowerInvariant();
            query = query.Where(p =>
                p.Title.ToLower().Contains(q) ||
                p.Description.ToLower().Contains(q) ||
                p.Category.ToLower().Contains(q));
        }

        var gigs = await query
            .OrderByDescending(p => p.CreatedAt)
            .Take(100)
            .ToListAsync(ct);

        return Ok(gigs.Select(ToProposalDto));
    }

    [HttpPost("proposals")]
    public async Task<IActionResult> CreateProposal([FromBody] CreateDealProposalRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Title) || request.Budget <= 0)
            return BadRequest(new { message = "Valid title and positive budget are required." });

        var userId = GetUserId();
        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user is null) return Unauthorized();

        if (request.DealId.HasValue)
        {
            var dealExists = await dbContext.SecureDeals.AnyAsync(d => d.Id == request.DealId.Value, ct);
            if (!dealExists) return NotFound(new { message = "Referenced deal was not found." });
        }

        var proposal = new DealProposal
        {
            Id = Guid.NewGuid(),
            DealId = request.DealId,
            AuthorUserId = userId,
            AuthorName = user.DisplayName,
            AuthorAvatar = user.AvatarUrl,
            Title = request.Title.Trim(),
            Category = string.IsNullOrWhiteSpace(request.Category) ? "General" : request.Category.Trim(),
            Budget = request.Budget,
            Currency = string.IsNullOrWhiteSpace(request.Currency) ? "BDT" : request.Currency.Trim().ToUpperInvariant(),
            Description = request.Description?.Trim() ?? string.Empty,
            EstimatedDays = Math.Max(1, request.EstimatedDays ?? 7),
            ProposalsCount = 0,
            Status = "Open",
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.DealProposals.Add(proposal);
        await dbContext.SaveChangesAsync(ct);

        return Ok(ToProposalDto(proposal));
    }

    private static bool IsParticipant(SecureDeal deal, Guid userId) =>
        deal.CreatorUserId == userId || deal.BuyerUserId == userId || deal.SellerUserId == userId;

    private async Task<string> GenerateUniqueDealCodeAsync(CancellationToken ct)
    {
        for (int i = 0; i < 10; i++)
        {
            var code = $"SD-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
            if (!await dbContext.SecureDeals.AnyAsync(d => d.DealCode == code, ct))
                return code;
        }
        return $"SD-{Guid.NewGuid().ToString("N")[..8].ToUpperInvariant()}";
    }

    private async Task<decimal> ConvertToUsdAsync(decimal amount, string currency, CancellationToken ct)
    {
        if (string.Equals(currency, "USD", StringComparison.OrdinalIgnoreCase))
            return Math.Round(amount, 2);

        var rate = (await dapperRepo.QuerySqlAsync<decimal>(
            "SELECT TOP 1 RatePerUSD FROM dbo.tbltrans_ExchangeRates WHERE CountryCode = 'BD'",
            cancellationToken: ct)).FirstOrDefault();

        var effectiveRate = rate > 0 ? rate : 110.20m;
        return Math.Round(amount / effectiveRate, 2);
    }

    private static object ToDealDto(SecureDeal d) => new
    {
        d.Id,
        d.DealCode,
        d.CreatorUserId,
        d.BuyerUserId,
        d.SellerUserId,
        d.Title,
        d.Description,
        d.Category,
        d.UserRole,
        d.CounterpartyName,
        d.CounterpartyAvatar,
        d.Amount,
        d.Currency,
        d.Status,
        d.Deadline,
        d.DeliveryProofUrl,
        d.DeliveryNotes,
        d.DisputeReason,
        d.CreatedAt,
        d.UpdatedAt
    };

    private static object ToTxDto(DealTransaction t) => new
    {
        t.Id,
        t.DealId,
        t.UserId,
        t.Title,
        t.Amount,
        t.Currency,
        t.Type,
        t.Status,
        t.ReferenceId,
        t.CreatedAt
    };

    private static object ToProposalDto(DealProposal p) => new
    {
        p.Id,
        p.DealId,
        p.AuthorUserId,
        p.AuthorName,
        p.AuthorAvatar,
        p.Title,
        p.Category,
        p.Budget,
        p.Currency,
        p.Description,
        p.EstimatedDays,
        p.ProposalsCount,
        p.Status,
        p.CreatedAt
    };
}

public sealed record CreateSecureDealRequest(
    string Title,
    string? Description,
    string? Category,
    string? UserRole,
    string? CounterpartyName,
    string? CounterpartyAvatar,
    Guid? CounterpartyUserId,
    decimal Amount,
    string? Currency,
    DateTimeOffset? Deadline,
    int? DeadlineDays
);

public sealed record FundDealRequest(string? PaymentMethod = "Wallet", string? ReferenceId = null);
public sealed record DeliverDealRequest(string? DeliveryProofUrl = null, string? DeliveryNotes = null);
public sealed record DisputeDealRequest(string? Reason = null);

public sealed record CreateDealProposalRequest(
    string Title,
    string? Category,
    decimal Budget,
    string? Currency,
    string? Description,
    int? EstimatedDays = 7,
    Guid? DealId = null
);
