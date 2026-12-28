namespace Project.Core.ViewModels
{
    public class AdminItemViewModel
    {
        public int ItemId { get; set; }
        public string ItemName { get; set; } = string.Empty;
        public string? Brand { get; set; }
        public string CategoryName { get; set; } = string.Empty;
        public string SellerName { get; set; } = string.Empty;
        public string? SellerEmail { get; set; }
        public decimal Price { get; set; }
        public int Quantity { get; set; }
        public string ConditionText { get; set; } = string.Empty;
        public string Status { get; set; } = string.Empty;
        public string StatusText { get; set; } = string.Empty;
        public string? RejectionReason { get; set; }
        public string? Province { get; set; }
        public string? ImageUrl { get; set; }
        public DateTime CreatedAt { get; set; }
    }
}
