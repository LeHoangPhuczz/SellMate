namespace Project.Core.ViewModels
{
    public class AdminOrderViewModel
    {
        public int OrderId { get; set; }
        public string ItemName { get; set; } = string.Empty;
        public string BuyerName { get; set; } = string.Empty;
        public string? BuyerPhone { get; set; }
        public string SellerName { get; set; } = string.Empty;
        public int Quantity { get; set; }
        public decimal UnitPrice { get; set; }
        public decimal TotalPrice { get; set; }
        public string PaymentMethodText { get; set; } = string.Empty;
        public bool IsPaid { get; set; }
        public string? ShippingAddress { get; set; }
        public string? Note { get; set; }
        public string? CancelReason { get; set; }
        public string Status { get; set; } = string.Empty;
        public string StatusText { get; set; } = string.Empty;
        public DateTime CreatedAt { get; set; }
        public DateTime? CompletedAt { get; set; }
    }
}
