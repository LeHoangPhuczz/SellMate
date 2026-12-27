namespace Project.Service.DTOs.Orders
{
    public class OrderDto
    {
        public int OrderId { get; set; }
        public int ItemId { get; set; }
        public string ItemName { get; set; } = string.Empty;
        public string? ItemImageUrl { get; set; }
        public string BuyerId { get; set; } = string.Empty;
        public string BuyerName { get; set; } = string.Empty;
        public string SellerId { get; set; } = string.Empty;
        public string SellerName { get; set; } = string.Empty;
        public string? SellerPhone { get; set; }
        public int Quantity { get; set; }
        public decimal UnitPrice { get; set; }
        public decimal TotalPrice { get; set; }
        public string PaymentMethod { get; set; } = "Cod";
        public bool IsPaid { get; set; }
        public string? ShippingAddress { get; set; }
        public string? BuyerPhone { get; set; }
        public string? Note { get; set; }
        public string? CancelReason { get; set; }
        public string Status { get; set; } = string.Empty;
        public bool HasReviewed { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? ConfirmedAt { get; set; }
        public DateTime? ShippedAt { get; set; }
        public DateTime? CompletedAt { get; set; }
        public DateTime? CancelledAt { get; set; }
    }
}
