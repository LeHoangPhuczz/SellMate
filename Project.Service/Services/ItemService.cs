using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;
using Project.Core.Enums;
using Project.Core.Interfaces.Persistence;
using Project.Core.Models;
using Project.Service.DTOs.Items;
using Project.Service.Interfaces;

namespace Project.Service.Services
{
    public class ItemService : IItemService
    {
        private readonly IUnitOfWork _unitOfWork;

        public ItemService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        private static readonly Expression<Func<Item, bool>> IsPublic =
            i => i.Status == ItemStatus.Available || i.Status == ItemStatus.Sold;

        public static readonly Expression<Func<Item, ItemDto>> ToDto = i => new ItemDto
        {
            ItemId = i.Id,
            ItemName = i.ItemName,
            Brand = i.Brand,
            Description = i.Description,
            KnownDefects = i.KnownDefects,
            Price = i.Price,
            OriginalPrice = i.OriginalPrice,
            IsNegotiable = i.IsNegotiable,
            Quantity = i.Quantity,
            Condition = i.Condition.ToString(),
            Status = i.Status.ToString(),
            RejectionReason = i.RejectionReason,
            Province = i.Province,
            Area = i.Area,
            DiscountPercent = i.DiscountPercent,
            CategoryId = i.CategoryId,
            CategoryName = i.Category.CategoryName,
            SellerId = i.SellerId,
            SellerName = i.Seller.FullName,
            SellerPhone = i.Seller.PhoneNumber,
            SellerAvatarUrl = i.Seller.AvatarUrl,
            CreatedAt = i.CreatedAt,
            ImageUrl = i.Images
                .OrderByDescending(img => img.IsPrimary).ThenBy(img => img.Id)
                .Select(img => img.ImageUrl)
                .FirstOrDefault(),
            Images = i.Images
                .OrderByDescending(img => img.IsPrimary).ThenBy(img => img.Id)
                .Select(img => new ItemImageDto
                {
                    ImageId = img.Id,
                    ImageUrl = img.ImageUrl,
                    IsPrimary = img.IsPrimary
                })
                .ToList()
        };

        public async Task<List<ItemDto>> GetAllAsync(
            int? categoryId = null,
            string? search = null,
            string? province = null,
            string? sellerId = null)
        {
            var query = _unitOfWork.Items.BuildQuery(IsPublic);

            if (!string.IsNullOrWhiteSpace(sellerId))
            {
                string sid = sellerId.Trim();
                query = query.Where(i => i.SellerId == sid);
            }

            if (categoryId.HasValue)
            {
                int id = categoryId.Value;
                query = query.Where(i => i.CategoryId == id || i.Category.ParentCategoryId == id);
            }

            if (!string.IsNullOrWhiteSpace(province))
            {
                string prov = province.Trim();
                query = query.Where(i => i.Province == prov);
            }

            if (!string.IsNullOrWhiteSpace(search))
            {
                string keyword = search.Trim();
                query = query.Where(i =>
                    i.ItemName.Contains(keyword) ||
                    (i.Brand != null && i.Brand.Contains(keyword)) ||
                    (i.Description != null && i.Description.Contains(keyword)) ||
                    i.Category.CategoryName.Contains(keyword));
            }

            return await query
                .OrderByDescending(i => i.CreatedAt)
                .Select(ToDto)
                .ToListAsync();
        }

        public async Task<ItemDto?> GetByIdAsync(int id)
        {
            return await _unitOfWork.Items
                .BuildQuery(i => i.Id == id && i.Status != ItemStatus.Rejected)
                .Select(ToDto)
                .FirstOrDefaultAsync();
        }

        public async Task<List<ItemDto>> GetMyItemsAsync(string sellerId)
        {
            return await _unitOfWork.Items
                .BuildQuery(i => i.SellerId == sellerId)
                .OrderByDescending(i => i.CreatedAt)
                .Select(ToDto)
                .ToListAsync();
        }

        public async Task<ItemDto> CreateAsync(string sellerId, CreateItemDto dto)
        {
            ValidateItemDto(dto);

            if (!await _unitOfWork.Categories.ExistsAsync(dto.CategoryId))
                throw new ArgumentException("Danh mục không tồn tại.");

            var (originalPrice, discountPercent) = CalculateDiscount(dto.Price, dto.OriginalPrice);

            var now = DateTime.UtcNow;
            var item = new Item
            {
                ItemName = dto.ItemName.Trim(),
                Brand = string.IsNullOrWhiteSpace(dto.Brand) ? null : dto.Brand.Trim(),
                Description = string.IsNullOrWhiteSpace(dto.Description) ? null : dto.Description.Trim(),
                KnownDefects = string.IsNullOrWhiteSpace(dto.KnownDefects) ? null : dto.KnownDefects.Trim(),
                Price = dto.Price,
                OriginalPrice = originalPrice,
                DiscountPercent = discountPercent,
                IsNegotiable = dto.IsNegotiable,
                Quantity = dto.Quantity,
                Condition = dto.Condition,
                Status = ItemStatus.Available,
                Province = string.IsNullOrWhiteSpace(dto.Province) ? null : dto.Province.Trim(),
                Area = string.IsNullOrWhiteSpace(dto.Area) ? null : dto.Area.Trim(),
                CategoryId = dto.CategoryId,
                SellerId = sellerId,
                CreatedAt = now
            };

            var validImageUrls = CleanImageUrls(dto.ImageUrls);
            for (int idx = 0; idx < validImageUrls.Count; idx++)
            {
                item.Images.Add(new ItemImage
                {
                    ImageUrl = validImageUrls[idx],
                    IsPrimary = idx == 0,
                    CreatedAt = now
                });
            }

            await _unitOfWork.Items.AddAsync(item);
            await _unitOfWork.SaveChangesAsync();

            return await _unitOfWork.Items
                .BuildQuery(i => i.Id == item.Id)
                .Select(ToDto)
                .FirstAsync();
        }

        public async Task<ItemDto> UpdateAsync(string sellerId, int itemId, CreateItemDto dto)
        {
            ValidateItemDto(dto);

            var item = await _unitOfWork.Items.GetByIdAsync(itemId)
                ?? throw new ArgumentException("Sản phẩm không tồn tại.");

            if (item.SellerId != sellerId)
                throw new UnauthorizedAccessException("Bạn không có quyền chỉnh sửa tin đăng này.");

            if (!await _unitOfWork.Categories.ExistsAsync(dto.CategoryId))
                throw new ArgumentException("Danh mục không tồn tại.");

            var (originalPrice, discountPercent) = CalculateDiscount(dto.Price, dto.OriginalPrice);

            item.ItemName = dto.ItemName.Trim();
            item.Brand = string.IsNullOrWhiteSpace(dto.Brand) ? null : dto.Brand.Trim();
            item.Description = string.IsNullOrWhiteSpace(dto.Description) ? null : dto.Description.Trim();
            item.KnownDefects = string.IsNullOrWhiteSpace(dto.KnownDefects) ? null : dto.KnownDefects.Trim();
            item.Price = dto.Price;
            item.OriginalPrice = originalPrice;
            item.DiscountPercent = discountPercent;
            item.IsNegotiable = dto.IsNegotiable;
            item.Quantity = dto.Quantity;
            item.Condition = dto.Condition;
            item.Province = string.IsNullOrWhiteSpace(dto.Province) ? null : dto.Province.Trim();
            item.Area = string.IsNullOrWhiteSpace(dto.Area) ? null : dto.Area.Trim();
            item.CategoryId = dto.CategoryId;

            if (item.Status == ItemStatus.Sold && dto.Quantity > 0)
            {
                item.Status = ItemStatus.Available;
            }

            if (dto.ImageUrls != null)
            {
                var oldImageIds = await _unitOfWork.ItemImages
                    .BuildQuery(img => img.ItemId == itemId)
                    .Select(img => img.Id)
                    .ToListAsync();

                if (oldImageIds.Count > 0)
                {
                    var oldImages = await _unitOfWork.ItemImages.GetByIdsAsync(oldImageIds);
                    foreach (var oldImg in oldImages)
                        _unitOfWork.ItemImages.Delete(oldImg);
                }

                var now = DateTime.UtcNow;
                var validImageUrls = CleanImageUrls(dto.ImageUrls);
                for (int idx = 0; idx < validImageUrls.Count; idx++)
                {
                    await _unitOfWork.ItemImages.AddAsync(new ItemImage
                    {
                        ItemId = item.Id,
                        ImageUrl = validImageUrls[idx],
                        IsPrimary = idx == 0,
                        CreatedAt = now
                    });
                }
            }

            _unitOfWork.Items.Update(item);
            await _unitOfWork.SaveChangesAsync();

            return await _unitOfWork.Items
                .BuildQuery(i => i.Id == item.Id)
                .Select(ToDto)
                .FirstAsync();
        }

        public async Task<ItemDto> ToggleVisibilityAsync(string sellerId, int itemId)
        {
            var item = await _unitOfWork.Items.GetByIdAsync(itemId)
                ?? throw new ArgumentException("Sản phẩm không tồn tại.");

            if (item.SellerId != sellerId)
                throw new UnauthorizedAccessException("Bạn không có quyền thao tác trên tin đăng này.");

            if (item.Status == ItemStatus.Hidden)
            {
                item.Status = item.Quantity > 0 ? ItemStatus.Available : ItemStatus.Sold;
            }
            else
            {
                item.Status = ItemStatus.Hidden;
            }

            _unitOfWork.Items.Update(item);
            await _unitOfWork.SaveChangesAsync();

            return await _unitOfWork.Items
                .BuildQuery(i => i.Id == item.Id)
                .Select(ToDto)
                .FirstAsync();
        }

        public async Task<bool> DeleteAsync(string sellerId, int itemId)
        {
            var item = await _unitOfWork.Items.GetByIdAsync(itemId);
            if (item == null)
                return false;

            if (item.SellerId != sellerId)
                throw new UnauthorizedAccessException("Bạn không có quyền xóa tin đăng này.");

            bool hasOrders = await _unitOfWork.Orders
                .BuildQuery(o => o.ItemId == itemId)
                .AnyAsync();

            if (hasOrders)
            {
                // Có lịch sử đơn hàng -> xóa mềm sang Hidden đúng quy ước
                item.Status = ItemStatus.Hidden;
                _unitOfWork.Items.Update(item);
            }
            else
            {
                var imgIds = await _unitOfWork.ItemImages
                    .BuildQuery(img => img.ItemId == itemId)
                    .Select(img => img.Id)
                    .ToListAsync();
                if (imgIds.Count > 0)
                {
                    var imgs = await _unitOfWork.ItemImages.GetByIdsAsync(imgIds);
                    foreach (var img in imgs)
                        _unitOfWork.ItemImages.Delete(img);
                }
                _unitOfWork.Items.Delete(item);
            }

            await _unitOfWork.SaveChangesAsync();
            return true;
        }

        private static void ValidateItemDto(CreateItemDto dto)
        {
            if (string.IsNullOrWhiteSpace(dto.ItemName))
                throw new ArgumentException("Vui lòng nhập tên sản phẩm.");

            if (dto.Price <= 0)
                throw new ArgumentException("Giá bán phải lớn hơn 0.");

            if (dto.Quantity < 1)
                throw new ArgumentException("Số lượng phải từ 1 trở lên.");
        }

        private static (decimal? OriginalPrice, int DiscountPercent) CalculateDiscount(decimal price, decimal? originalPrice)
        {
            if (originalPrice.HasValue && originalPrice.Value > price)
            {
                int pct = (int)Math.Round((originalPrice.Value - price) / originalPrice.Value * 100m);
                return (originalPrice.Value, pct);
            }
            return (null, 0);
        }

        private static List<string> CleanImageUrls(List<string>? urls)
        {
            return (urls ?? new List<string>())
                .Where(u => !string.IsNullOrWhiteSpace(u))
                .Select(u => u.Trim())
                .Take(10)
                .ToList();
        }
    }
}
