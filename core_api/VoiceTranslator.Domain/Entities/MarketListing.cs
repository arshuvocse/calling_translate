namespace VoiceTranslator.Domain.Entities;

/// <summary>
/// Persistent Marketplace product or service listing backed by SQL Server.
/// </summary>
public sealed class MarketListing
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid SellerId { get; set; }
    public string SellerName { get; set; } = string.Empty;
    public string? SellerAvatar { get; set; }
    public string Title { get; set; } = string.Empty;
    public decimal Price { get; set; }
    public string Category { get; set; } = "General";
    public string ListingType { get; set; } = "Sell"; // Sell, Buy, Service
    public string Condition { get; set; } = "New";
    public string Location { get; set; } = "Dhaka";
    public string Description { get; set; } = string.Empty;
    public string ImagesJson { get; set; } = "[]";
    public string SpecsJson { get; set; } = "{}";
    public int ViewsCount { get; set; }
    public int LikesCount { get; set; }
    public bool IsFeatured { get; set; }
    public string Status { get; set; } = "Active";
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public AppUser? Seller { get; set; }
}
