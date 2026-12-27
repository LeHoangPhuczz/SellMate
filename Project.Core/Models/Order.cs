using Project.Core.Enums;

namespace Project.Core.Models
{
    public class Order : BaseEntity
    {
        public int ItemId { get; set; }

        public string BuyerId { get; set; } = string.Empty;

        public string SellerId { get; set; } = string.Empty;

        public int Quantity { get; set; } = 1;

        public decimal UnitPrice { get; set; }

        public decimal TotalPrice { get; set; }

        public PaymentMethod PaymentMethod { get; set; } = PaymentMethod.Cod;

        public bool IsPaid { get; set; }

        public string? ShippingAddress { get; set; }

        public string? BuyerPhone { get; set; }

        public string? Note { get; set; }

        public string? CancelReason { get; set; }

        public OrderStatus Status { get; set; } = OrderStatus.Pending;

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public DateTime? ConfirmedAt { get; set; }

        public DateTime? ShippedAt { get; set; }

        public DateTime? CompletedAt { get; set; }

        public DateTime? CancelledAt { get; set; }

        // Navigation
        public Item Item { get; set; } = null!;

        public ApplicationUser Buyer { get; set; } = null!;

        public ApplicationUser Seller { get; set; } = null!;
    }
}
