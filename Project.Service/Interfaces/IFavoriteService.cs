using Project.Service.DTOs.Items;

namespace Project.Service.Interfaces
{
    public interface IFavoriteService
    {
        Task<List<ItemDto>> GetMyFavoritesAsync(string userId);
        Task<List<int>> GetMyFavoriteIdsAsync(string userId);
        Task<bool> ToggleFavoriteAsync(string userId, int itemId);
    }
}
