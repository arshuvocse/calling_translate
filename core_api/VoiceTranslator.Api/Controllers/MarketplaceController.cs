using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text.Json;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class MarketplaceController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet("listings")]
    [AllowAnonymous]
    public async Task<IActionResult> GetListings(
        [FromQuery] string? category = null,
        [FromQuery] string? search = null,
        [FromQuery] string? type = null,
        [FromQuery] Guid? sellerId = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 30,
        CancellationToken ct = default)
    {
        var currentUserId = TryGetUserId();
        var clampedPage = Math.Max(1, page);
        var clampedSize = Math.Clamp(pageSize, 1, 100);

        var query = dbContext.MarketListings
            .AsNoTracking()
            .Where(l => l.Status == "Active");

        if (!string.IsNullOrWhiteSpace(category) && !category.Equals("All", StringComparison.OrdinalIgnoreCase))
        {
            var cat = category.Trim().ToLowerInvariant();
            query = query.Where(l => l.Category.ToLower().Contains(cat));
        }

        if (!string.IsNullOrWhiteSpace(type) && !type.Equals("All", StringComparison.OrdinalIgnoreCase))
        {
            var typ = type.Trim().ToLowerInvariant();
            query = query.Where(l => l.ListingType.ToLower() == typ);
        }

        if (sellerId.HasValue && sellerId.Value != Guid.Empty)
        {
            query = query.Where(l => l.SellerId == sellerId.Value);
        }

        if (!string.IsNullOrWhiteSpace(search))
        {
            var q = search.Trim().ToLowerInvariant();
            query = query.Where(l =>
                l.Title.ToLower().Contains(q) ||
                l.Description.ToLower().Contains(q) ||
                l.Category.ToLower().Contains(q) ||
                l.Location.ToLower().Contains(q));
        }

        var items = await query
            .OrderByDescending(l => l.IsFeatured)
            .ThenByDescending(l => l.CreatedAt)
            .Skip((clampedPage - 1) * clampedSize)
            .Take(clampedSize)
            .ToListAsync(ct);

        HashSet<Guid> savedIds = [];
        if (currentUserId != Guid.Empty && items.Count > 0)
        {
            var ids = items.Select(i => i.Id).ToList();
            savedIds = (await dbContext.SavedContents
                .AsNoTracking()
                .Where(s => s.UserId == currentUserId && s.ContentType == "MarketListing" && ids.Contains(s.ContentId))
                .Select(s => s.ContentId)
                .ToListAsync(ct))
                .ToHashSet();
        }

        return Ok(items.Select(i => ToDto(i, savedIds.Contains(i.Id))));
    }

    [HttpGet("listings/{id:guid}")]
    [AllowAnonymous]
    public async Task<IActionResult> GetListingById(Guid id, CancellationToken ct = default)
    {
        var item = await dbContext.MarketListings.FirstOrDefaultAsync(l => l.Id == id && l.Status == "Active", ct);
        if (item == null) return NotFound(new { message = "Listing not found." });

        item.ViewsCount++;
        await dbContext.SaveChangesAsync(ct);

        var currentUserId = TryGetUserId();
        var isFav = currentUserId != Guid.Empty && await dbContext.SavedContents
            .AnyAsync(s => s.UserId == currentUserId && s.ContentType == "MarketListing" && s.ContentId == id, ct);

        return Ok(ToDto(item, isFav));
    }

    [HttpPost("listings")]
    public async Task<IActionResult> CreateListing([FromBody] CreateMarketListingRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.Title) || request.Price < 0)
            return BadRequest(new { message = "Valid title and non-negative price are required." });

        var userId = RequireUserId();
        var user = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null) return Unauthorized();

        var listing = new MarketListing
        {
            Id = Guid.NewGuid(),
            SellerId = userId,
            SellerName = user.DisplayName,
            SellerAvatar = user.AvatarUrl,
            Title = request.Title.Trim(),
            Price = request.Price,
            Category = string.IsNullOrWhiteSpace(request.Category) ? "General" : request.Category.Trim(),
            ListingType = string.IsNullOrWhiteSpace(request.Type) ? "Sell" : request.Type.Trim(),
            Condition = string.IsNullOrWhiteSpace(request.Condition) ? "New" : request.Condition.Trim(),
            Location = string.IsNullOrWhiteSpace(request.Location) ? (user.Country ?? "Dhaka") : request.Location.Trim(),
            Description = request.Description?.Trim() ?? string.Empty,
            ImagesJson = JsonSerializer.Serialize(request.Images ?? []),
            SpecsJson = JsonSerializer.Serialize(request.Specs ?? new Dictionary<string, string>()),
            Status = "Active",
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.MarketListings.Add(listing);
        await dbContext.SaveChangesAsync(ct);

        return CreatedAtAction(nameof(GetListingById), new { id = listing.Id }, ToDto(listing, false));
    }

    [HttpPut("listings/{id:guid}")]
    public async Task<IActionResult> UpdateListing(Guid id, [FromBody] UpdateMarketListingRequest request, CancellationToken ct = default)
    {
        var userId = RequireUserId();
        var listing = await dbContext.MarketListings.FirstOrDefaultAsync(l => l.Id == id && l.Status != "Deleted", ct);
        if (listing == null) return NotFound(new { message = "Listing not found." });
        if (listing.SellerId != userId) return Forbid();

        if (request.Price.HasValue && request.Price.Value < 0)
            return BadRequest(new { message = "Price cannot be negative." });

        if (!string.IsNullOrWhiteSpace(request.Title)) listing.Title = request.Title.Trim();
        if (request.Description != null) listing.Description = request.Description.Trim();
        if (!string.IsNullOrWhiteSpace(request.Category)) listing.Category = request.Category.Trim();
        if (!string.IsNullOrWhiteSpace(request.Condition)) listing.Condition = request.Condition.Trim();
        if (request.Price.HasValue) listing.Price = request.Price.Value;
        if (!string.IsNullOrWhiteSpace(request.Location)) listing.Location = request.Location.Trim();
        if (!string.IsNullOrWhiteSpace(request.Status)) listing.Status = request.Status.Trim();

        if (!string.IsNullOrWhiteSpace(request.ImagesJson))
        {
            listing.ImagesJson = request.ImagesJson;
        }
        else if (request.Images != null)
        {
            listing.ImagesJson = JsonSerializer.Serialize(request.Images);
        }

        if (!string.IsNullOrWhiteSpace(request.Currency))
        {
            Dictionary<string, string> specs;
            try { specs = JsonSerializer.Deserialize<Dictionary<string, string>>(listing.SpecsJson) ?? []; }
            catch { specs = []; }
            specs["currency"] = request.Currency.Trim().ToUpperInvariant();
            listing.SpecsJson = JsonSerializer.Serialize(specs);
        }

        await dbContext.SaveChangesAsync(ct);

        var isFav = await dbContext.SavedContents
            .AnyAsync(s => s.UserId == userId && s.ContentType == "MarketListing" && s.ContentId == id, ct);

        return Ok(ToDto(listing, isFav));
    }

    [HttpDelete("listings/{id:guid}")]
    public async Task<IActionResult> DeleteListing(Guid id, CancellationToken ct = default)
    {
        var userId = RequireUserId();
        var listing = await dbContext.MarketListings.FirstOrDefaultAsync(l => l.Id == id, ct);
        if (listing == null) return NotFound(new { message = "Listing not found." });
        if (listing.SellerId != userId) return Forbid();

        listing.Status = "Deleted";
        await dbContext.SaveChangesAsync(ct);
        return NoContent();
    }

    [HttpPost("listings/{id:guid}/favorite")]
    public async Task<IActionResult> ToggleFavorite(Guid id, CancellationToken ct = default)
    {
        var userId = RequireUserId();
        var listing = await dbContext.MarketListings.FirstOrDefaultAsync(l => l.Id == id && l.Status == "Active", ct);
        if (listing == null) return NotFound(new { message = "Listing not found." });

        var existing = await dbContext.SavedContents.FirstOrDefaultAsync(
            s => s.UserId == userId && s.ContentType == "MarketListing" && s.ContentId == id, ct);

        bool isFavorite;
        if (existing != null)
        {
            dbContext.SavedContents.Remove(existing);
            listing.LikesCount = Math.Max(0, listing.LikesCount - 1);
            isFavorite = false;
        }
        else
        {
            dbContext.SavedContents.Add(new SavedContent
            {
                UserId = userId,
                ContentType = "MarketListing",
                ContentId = id,
                CreatedAt = DateTime.UtcNow
            });
            listing.LikesCount++;
            isFavorite = true;
        }

        await dbContext.SaveChangesAsync(ct);
        return Ok(new { id, isFavorite, likesCount = listing.LikesCount });
    }

    [HttpPost("orders")]
    public async Task<IActionResult> CreateOrder([FromBody] CreateMarketOrderRequest request, CancellationToken ct = default)
    {
        if (request.ListingId == Guid.Empty)
            return BadRequest(new { message = "ListingId is required." });
        if (request.Quantity <= 0)
            return BadRequest(new { message = "Quantity must be at least 1." });
        if (string.IsNullOrWhiteSpace(request.ShippingAddress))
            return BadRequest(new { message = "ShippingAddress is required." });

        var buyerId = RequireUserId();
        var listing = await dbContext.MarketListings.FirstOrDefaultAsync(l => l.Id == request.ListingId && l.Status == "Active", ct);
        if (listing == null) return NotFound(new { message = "Active listing not found." });

        var orderNumber = $"ORD-{DateTime.UtcNow:yyyyMMdd}-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
        var unitPrice = listing.Price;
        var totalAmount = Math.Round(unitPrice * request.Quantity, 2);

        var order = new MarketOrder
        {
            Id = Guid.NewGuid(),
            OrderNumber = orderNumber,
            ListingId = listing.Id,
            BuyerId = buyerId,
            SellerId = listing.SellerId,
            Quantity = request.Quantity,
            UnitPrice = unitPrice,
            TotalAmount = totalAmount,
            Currency = string.IsNullOrWhiteSpace(request.Currency) ? "BDT" : request.Currency.Trim().ToUpperInvariant(),
            PaymentMethod = string.IsNullOrWhiteSpace(request.PaymentMethod) ? "CashOnDelivery" : request.PaymentMethod.Trim(),
            PaymentStatus = "Pending",
            OrderStatus = "Placed",
            ShippingAddress = request.ShippingAddress.Trim(),
            ContactPhone = request.ContactPhone?.Trim(),
            Notes = request.Notes?.Trim(),
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.MarketOrders.Add(order);
        await dbContext.SaveChangesAsync(ct);

        return Ok(new MarketOrderDto(
            order.Id,
            order.OrderNumber,
            order.ListingId,
            listing.Title,
            order.BuyerId,
            order.SellerId,
            order.Quantity,
            order.UnitPrice,
            order.TotalAmount,
            order.Currency,
            order.PaymentMethod,
            order.PaymentStatus,
            order.OrderStatus,
            order.ShippingAddress,
            order.ContactPhone,
            order.Notes,
            order.CreatedAt
        ));
    }

    [HttpGet("orders/my")]
    public async Task<IActionResult> GetMyOrders(CancellationToken ct = default)
    {
        var userId = RequireUserId();

        var orders = await dbContext.MarketOrders
            .AsNoTracking()
            .Include(o => o.Listing)
            .Where(o => o.BuyerId == userId || o.SellerId == userId)
            .OrderByDescending(o => o.CreatedAt)
            .Take(100)
            .ToListAsync(ct);

        var dtos = orders.Select(o => new MarketOrderDto(
            o.Id,
            o.OrderNumber,
            o.ListingId,
            o.Listing?.Title ?? "Listing",
            o.BuyerId,
            o.SellerId,
            o.Quantity,
            o.UnitPrice,
            o.TotalAmount,
            o.Currency,
            o.PaymentMethod,
            o.PaymentStatus,
            o.OrderStatus,
            o.ShippingAddress,
            o.ContactPhone,
            o.Notes,
            o.CreatedAt
        )).ToList();

        var buyerOrders = dtos.Where(o => o.BuyerId == userId).ToList();
        var sellerOrders = dtos.Where(o => o.SellerId == userId).ToList();

        return Ok(new
        {
            buyerOrders,
            sellerOrders,
            orders = dtos
        });
    }

    private Guid TryGetUserId()
    {
        var sub = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(sub, out var id) ? id : Guid.Empty;
    }

    private Guid RequireUserId()
    {
        var id = TryGetUserId();
        if (id == Guid.Empty) throw new UnauthorizedAccessException("Authenticated user id is missing.");
        return id;
    }

    private static MarketListingDto ToDto(MarketListing l, bool isFavorite)
    {
        List<string> images;
        Dictionary<string, string> specs;
        try { images = JsonSerializer.Deserialize<List<string>>(l.ImagesJson) ?? []; } catch { images = []; }
        try { specs = JsonSerializer.Deserialize<Dictionary<string, string>>(l.SpecsJson) ?? []; } catch { specs = []; }

        return new MarketListingDto(
            l.Id,
            l.Title,
            l.Price,
            l.Category,
            l.ListingType,
            l.Condition,
            l.Location,
            l.Description,
            images,
            l.SellerId,
            l.SellerName,
            l.SellerAvatar,
            specs,
            l.ViewsCount,
            l.LikesCount,
            l.IsFeatured,
            isFavorite,
            l.CreatedAt
        );
    }
}

public sealed record CreateMarketListingRequest(
    string Title,
    decimal Price,
    string? Category,
    string? Type,
    string? Condition,
    string? Location,
    string? Description,
    List<string>? Images,
    Dictionary<string, string>? Specs
);

public sealed record MarketListingDto(
    Guid Id,
    string Title,
    decimal Price,
    string Category,
    string Type,
    string Condition,
    string Location,
    string Description,
    List<string> Images,
    Guid SellerId,
    string SellerName,
    string? SellerAvatar,
    Dictionary<string, string> Specs,
    int ViewsCount,
    int LikesCount,
    bool IsFeatured,
    bool IsFavorite,
    DateTimeOffset CreatedAt
);

public sealed record UpdateMarketListingRequest(
    string? Title = null,
    string? Description = null,
    string? Category = null,
    string? Condition = null,
    decimal? Price = null,
    string? Currency = null,
    string? Location = null,
    string? ImagesJson = null,
    List<string>? Images = null,
    string? Status = null
);

public sealed record CreateMarketOrderRequest(
    Guid ListingId,
    int Quantity = 1,
    string? Currency = "BDT",
    string? PaymentMethod = "CashOnDelivery",
    string ShippingAddress = "",
    string? ContactPhone = null,
    string? Notes = null
);

public sealed record MarketOrderDto(
    Guid Id,
    string OrderNumber,
    Guid ListingId,
    string ListingTitle,
    Guid BuyerId,
    Guid SellerId,
    int Quantity,
    decimal UnitPrice,
    decimal TotalAmount,
    string Currency,
    string PaymentMethod,
    string PaymentStatus,
    string OrderStatus,
    string ShippingAddress,
    string? ContactPhone,
    string? Notes,
    DateTimeOffset CreatedAt
);
