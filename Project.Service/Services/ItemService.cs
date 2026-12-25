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

        private static readonly Expression<Func<Item, ItemDto>> ToDto = i => new ItemDto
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

        public async Task<List<ItemDto>> GetAllAsync(int? categoryId = null, string? search = null, string? province = null)
        {
            var query = _unitOfWork.Items.BuildQuery(IsPublic);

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
                .BuildQuery(IsPublic)
                .Where(i => i.Id == id)
                .Select(ToDto)
                .FirstOrDefaultAsync();
        }

        public async Task<ItemDto> CreateAsync(string sellerId, CreateItemDto dto)
        {
            if (string.IsNullOrWhiteSpace(dto.ItemName))
                throw new ArgumentException("Vui lòng nhập tên sản phẩm.");

            if (dto.Price <= 0)
                throw new ArgumentException("Giá bán phải lớn hơn 0.");

            if (dto.Quantity < 1)
                throw new ArgumentException("Số lượng phải từ 1 trở lên.");

            if (!await _unitOfWork.Categories.ExistsAsync(dto.CategoryId))
                throw new ArgumentException("Danh mục không tồn tại.");

            int discountPercent = 0;
            decimal? originalPrice = dto.OriginalPrice;
            if (originalPrice.HasValue && originalPrice.Value > dto.Price)
            {
                discountPercent = (int)Math.Round(
                    (originalPrice.Value - dto.Price) / originalPrice.Value * 100m);
            }
            else
            {
                originalPrice = null;
            }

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

            var validImageUrls = (dto.ImageUrls ?? new List<string>())
                .Where(u => !string.IsNullOrWhiteSpace(u))
                .Select(u => u.Trim())
                .Take(10)
                .ToList();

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
    }
}
