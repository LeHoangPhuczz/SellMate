namespace Project.Service.DTOs.Items
{
    public class ItemDto
    {
        public int ItemId { get; set; }
        public string ItemName { get; set; } = string.Empty;
        public string? Brand { get; set; }
        public string? Description { get; set; }
        public string? KnownDefects { get; set; }
        public decimal Price { get; set; }
        public decimal? OriginalPrice { get; set; }
        public bool IsNegotiable { get; set; }
        public int Quantity { get; set; }
        public string Condition { get; set; } = string.Empty;
        public string Status { get; set; } = string.Empty;
        public string? RejectionReason { get; set; }
        public string? Province { get; set; }
        public string? Area { get; set; }
        public int DiscountPercent { get; set; }
        public int CategoryId { get; set; }
        public string CategoryName { get; set; } = string.Empty;
        public string SellerId { get; set; } = string.Empty;
        public string SellerName { get; set; } = string.Empty;
        public string? SellerPhone { get; set; }
        public string? SellerAvatarUrl { get; set; }
        public DateTime CreatedAt { get; set; }
        public string? ImageUrl { get; set; }
        public List<ItemImageDto> Images { get; set; } = new();
    }
}
