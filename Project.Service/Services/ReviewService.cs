using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Project.Core.Enums;
using Project.Core.Interfaces.Persistence;
using Project.Core.Models;
using Project.Service.DTOs.Reviews;
using Project.Service.Interfaces;

namespace Project.Service.Services
{
    public class ReviewService : IReviewService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly INotificationService _notificationService;

        public ReviewService(
            IUnitOfWork unitOfWork,
            UserManager<ApplicationUser> userManager,
            INotificationService notificationService)
        {
            _unitOfWork = unitOfWork;
            _userManager = userManager;
            _notificationService = notificationService;
        }

        public async Task<ReviewDto> CreateReviewAsync(string reviewerId, CreateReviewDto dto)
        {
            if (dto.Rating < 1 || dto.Rating > 5)
                throw new ArgumentException("Số sao đánh giá phải từ 1 đến 5.");

            var order = await _unitOfWork.Orders.GetByIdAsync(dto.OrderId)
                ?? throw new ArgumentException("Đơn hàng không tồn tại.");

            if (order.BuyerId != reviewerId)
                throw new UnauthorizedAccessException("Chỉ người mua của đơn hàng này mới được đánh giá.");

            if (order.Status != OrderStatus.Completed)
                throw new InvalidOperationException("Chỉ có thể đánh giá sau khi đơn hàng đã hoàn tất nhận hàng.");

            bool alreadyReviewed = await _unitOfWork.Reviews
                .BuildQuery(r => r.OrderId == order.Id && r.ReviewerId == reviewerId)
                .AnyAsync();

            if (alreadyReviewed)
                throw new InvalidOperationException("Bạn đã đánh giá đơn hàng này rồi.");

            var review = new Review
            {
                OrderId = order.Id,
                ItemId = order.ItemId,
                ReviewerId = reviewerId,
                SellerId = order.SellerId,
                Rating = dto.Rating,
                Comment = string.IsNullOrWhiteSpace(dto.Comment) ? null : dto.Comment.Trim(),
                CreatedAt = DateTime.UtcNow
            };

            await _unitOfWork.Reviews.AddAsync(review);
            await _notificationService.AddAsync(
                order.SellerId,
                $"Bạn nhận được đánh giá {dto.Rating} sao",
                string.IsNullOrWhiteSpace(dto.Comment)
                    ? $"Người mua vừa chấm {dto.Rating}/5 sao cho đơn #{order.Id}."
                    : $"Đơn #{order.Id} ({dto.Rating}/5★): {dto.Comment.Trim()}",
                "Review",
                order.Id);
            await _unitOfWork.SaveChangesAsync();

            return await _unitOfWork.Reviews
                .BuildQuery(r => r.Id == review.Id)
                .Select(r => new ReviewDto
                {
                    ReviewId = r.Id,
                    OrderId = r.OrderId,
                    ItemId = r.ItemId,
                    ItemName = r.Item.ItemName,
                    ItemImageUrl = r.Item.Images
                        .OrderByDescending(img => img.IsPrimary).ThenBy(img => img.Id)
                        .Select(img => img.ImageUrl)
                        .FirstOrDefault(),
                    ReviewerName = r.Reviewer.FullName,
                    Rating = r.Rating,
                    Comment = r.Comment,
                    CreatedAt = r.CreatedAt
                })
                .FirstAsync();
        }

        public async Task<SellerProfileDto?> GetSellerProfileAsync(string sellerId)
        {
            var seller = await _userManager.FindByIdAsync(sellerId);
            if (seller == null)
                return null;

            var activeItemsCount = await _unitOfWork.Items
                .BuildQuery(i => i.SellerId == sellerId && i.Status == ItemStatus.Available)
                .CountAsync();

            var soldOrdersCount = await _unitOfWork.Orders
                .BuildQuery(o => o.SellerId == sellerId && o.Status == OrderStatus.Completed)
                .CountAsync();

            var reviews = await _unitOfWork.Reviews
                .BuildQuery(r => r.SellerId == sellerId)
                .OrderByDescending(r => r.CreatedAt)
                .Select(r => new ReviewDto
                {
                    ReviewId = r.Id,
                    OrderId = r.OrderId,
                    ItemId = r.ItemId,
                    ItemName = r.Item.ItemName,
                    ItemImageUrl = r.Item.Images
                        .OrderByDescending(img => img.IsPrimary).ThenBy(img => img.Id)
                        .Select(img => img.ImageUrl)
                        .FirstOrDefault(),
                    ReviewerName = r.Reviewer.FullName,
                    Rating = r.Rating,
                    Comment = r.Comment,
                    CreatedAt = r.CreatedAt
                })
                .ToListAsync();

            int total = reviews.Count;
            double avg = total > 0 ? Math.Round(reviews.Average(r => r.Rating), 1) : 0.0;

            return new SellerProfileDto
            {
                SellerId = seller.Id,
                FullName = seller.FullName,
                PhoneNumber = seller.PhoneNumber,
                AvatarUrl = seller.AvatarUrl,
                Bio = seller.Bio,
                JoinedAt = seller.CreatedAt,
                ActiveItemsCount = activeItemsCount,
                SoldOrdersCount = soldOrdersCount,
                AverageRating = avg,
                TotalReviews = total,
                PositiveCount = reviews.Count(r => r.Rating >= 4),
                NeutralCount = reviews.Count(r => r.Rating == 3),
                NegativeCount = reviews.Count(r => r.Rating <= 2),
                Reviews = reviews
            };
        }
    }
}
