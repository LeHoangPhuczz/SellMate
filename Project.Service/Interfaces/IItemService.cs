using Project.Service.DTOs.Items;

namespace Project.Service.Interfaces
{
    public interface IItemService
    {
        Task<List<ItemDto>> GetAllAsync(
            int? categoryId = null,
            string? search = null,
            string? province = null,
            string? sellerId = null);
        Task<ItemDto?> GetByIdAsync(int id);
        Task<List<ItemDto>> GetMyItemsAsync(string sellerId);
        Task<ItemDto> CreateAsync(string sellerId, CreateItemDto dto);
        Task<ItemDto> UpdateAsync(string sellerId, int itemId, CreateItemDto dto);
        Task<ItemDto> ToggleVisibilityAsync(string sellerId, int itemId);
        Task<bool> DeleteAsync(string sellerId, int itemId);
    }
}
