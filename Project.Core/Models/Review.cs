namespace Project.Core.Models
{
    public class Review : BaseEntity
    {
        public int OrderId { get; set; }

        public int ItemId { get; set; }

        public string ReviewerId { get; set; } = string.Empty;

        public string SellerId { get; set; } = string.Empty;

        public int Rating { get; set; } = 5;

        public string? Comment { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public Order Order { get; set; } = null!;

        public Item Item { get; set; } = null!;

        public ApplicationUser Reviewer { get; set; } = null!;

        public ApplicationUser Seller { get; set; } = null!;
    }
}
