namespace Project.Core.ViewModels
{
    public class AdminReviewViewModel
    {
        public int ReviewId { get; set; }
        public int OrderId { get; set; }
        public string ItemName { get; set; } = string.Empty;
        public string ReviewerName { get; set; } = string.Empty;
        public string SellerName { get; set; } = string.Empty;
        public int Rating { get; set; }
        public string? Comment { get; set; }
        public DateTime CreatedAt { get; set; }
    }
}
