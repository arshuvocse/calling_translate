namespace VoiceTranslator.Domain.Entities;

public sealed class MarketOrder
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string OrderNumber { get; set; } = string.Empty;
    public Guid ListingId { get; set; }
    public Guid BuyerId { get; set; }
    public Guid SellerId { get; set; }
    public int Quantity { get; set; } = 1;
    public decimal UnitPrice { get; set; }
    public decimal TotalAmount { get; set; }
    public string Currency { get; set; } = "BDT";
    public string PaymentMethod { get; set; } = "CashOnDelivery"; // CashOnDelivery, Wallet, bKash, Nagad, Card
    public string PaymentStatus { get; set; } = "Pending"; // Pending, Paid, Refunded
    public string OrderStatus { get; set; } = "Placed"; // Placed, Confirmed, Shipped, Delivered, Cancelled
    public string ShippingAddress { get; set; } = string.Empty;
    public string? ContactPhone { get; set; }
    public string? Notes { get; set; }
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? UpdatedAt { get; set; }

    public MarketListing? Listing { get; set; }
    public AppUser? Buyer { get; set; }
    public AppUser? Seller { get; set; }
}
