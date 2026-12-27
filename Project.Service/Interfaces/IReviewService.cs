using Project.Service.DTOs.Reviews;

namespace Project.Service.Interfaces
{
    public interface IReviewService
    {
        Task<ReviewDto> CreateReviewAsync(string reviewerId, CreateReviewDto dto);
        Task<SellerProfileDto?> GetSellerProfileAsync(string sellerId);
    }
}
