using Project.Core.ViewModels;

namespace Project.Service.Interfaces
{
    public interface IAdminService
    {
        Task<AdminDashboardViewModel> GetDashboardAsync();

        // Sản phẩm
        Task<List<AdminItemViewModel>> SearchItemsAsync(string? search = null, string? status = null);
        Task ApproveItemAsync(int itemId);
        Task RejectItemAsync(int itemId, string reason);
        Task ToggleItemHideAsync(int itemId);

        // Danh mục
        Task<List<AdminCategoryViewModel>> GetCategoriesAsync();
        Task<AdminCategoryFormViewModel?> GetCategoryForEditAsync(int id);
        Task SaveCategoryAsync(AdminCategoryFormViewModel model);
        Task ToggleCategoryActiveAsync(int id);

        // Đơn hàng
        Task<List<AdminOrderViewModel>> SearchOrdersAsync(string? status = null, string? search = null);

        // Người dùng
        Task<List<AdminUserViewModel>> SearchUsersAsync(string? search = null);
        Task ToggleUserActiveAsync(string userId);

        // Đánh giá
        Task<List<AdminReviewViewModel>> GetReviewsAsync();
        Task DeleteReviewAsync(int reviewId);
    }
}
