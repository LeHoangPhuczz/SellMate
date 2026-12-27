using System.ComponentModel.DataAnnotations;

namespace Project.Service.DTOs.Reviews
{
    public class CreateReviewDto
    {
        [Required]
        public int OrderId { get; set; }

        [Range(1, 5, ErrorMessage = "Số sao đánh giá từ 1 đến 5.")]
        public int Rating { get; set; } = 5;

        [MaxLength(500)]
        public string? Comment { get; set; }
    }

    public class ReviewDto
    {
        public int ReviewId { get; set; }
        public int OrderId { get; set; }
        public int ItemId { get; set; }
        public string ItemName { get; set; } = string.Empty;
        public string? ItemImageUrl { get; set; }
        public string ReviewerName { get; set; } = string.Empty;
        public int Rating { get; set; }
        public string? Comment { get; set; }
        public DateTime CreatedAt { get; set; }
    }

    public class SellerProfileDto
    {
        public string SellerId { get; set; } = string.Empty;
        public string FullName { get; set; } = string.Empty;
        public string? PhoneNumber { get; set; }
        public string? AvatarUrl { get; set; }
        public string? Bio { get; set; }
        public DateTime JoinedAt { get; set; }
        public int ActiveItemsCount { get; set; }
        public int SoldOrdersCount { get; set; }
        public double AverageRating { get; set; }
        public int TotalReviews { get; set; }
        public int PositiveCount { get; set; }
        public int NeutralCount { get; set; }
        public int NegativeCount { get; set; }
        public List<ReviewDto> Reviews { get; set; } = new();
    }
}
