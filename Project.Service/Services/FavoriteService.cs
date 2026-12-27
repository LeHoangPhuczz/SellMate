using Microsoft.EntityFrameworkCore;
using Project.Core.Enums;
using Project.Core.Interfaces.Persistence;
using Project.Core.Models;
using Project.Service.DTOs.Items;
using Project.Service.Interfaces;

namespace Project.Service.Services
{
    public class FavoriteService : IFavoriteService
    {
        private readonly IUnitOfWork _unitOfWork;

        public FavoriteService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        public async Task<List<ItemDto>> GetMyFavoritesAsync(string userId)
        {
            var favItemIds = await _unitOfWork.Favorites
                .BuildQuery(f => f.UserId == userId)
                .OrderByDescending(f => f.CreatedAt)
                .Select(f => f.ItemId)
                .ToListAsync();

            if (favItemIds.Count == 0)
                return new List<ItemDto>();

            var items = await _unitOfWork.Items
                .BuildQuery(i => favItemIds.Contains(i.Id) &&
                    (i.Status == ItemStatus.Available || i.Status == ItemStatus.Sold))
                .Select(ItemService.ToDto)
                .ToListAsync();

            var orderMap = favItemIds
                .Select((id, index) => new { id, index })
                .ToDictionary(x => x.id, x => x.index);

            return items.OrderBy(i => orderMap.GetValueOrDefault(i.ItemId, 9999)).ToList();
        }

        public async Task<List<int>> GetMyFavoriteIdsAsync(string userId)
        {
            return await _unitOfWork.Favorites
                .BuildQuery(f => f.UserId == userId)
                .Select(f => f.ItemId)
                .ToListAsync();
        }

        public async Task<bool> ToggleFavoriteAsync(string userId, int itemId)
        {
            if (!await _unitOfWork.Items.ExistsAsync(itemId))
                throw new ArgumentException("Sản phẩm không tồn tại.");

            var existingId = await _unitOfWork.Favorites
                .BuildQuery(f => f.UserId == userId && f.ItemId == itemId)
                .Select(f => (int?)f.Id)
                .FirstOrDefaultAsync();

            if (existingId.HasValue)
            {
                var tracked = await _unitOfWork.Favorites.GetByIdAsync(existingId.Value);
                if (tracked != null)
                {
                    _unitOfWork.Favorites.Delete(tracked);
                    await _unitOfWork.SaveChangesAsync();
                }
                return false;
            }

            await _unitOfWork.Favorites.AddAsync(new Favorite
            {
                UserId = userId,
                ItemId = itemId,
                CreatedAt = DateTime.UtcNow
            });
            await _unitOfWork.SaveChangesAsync();
            return true;
        }
    }
}
