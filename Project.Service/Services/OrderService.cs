using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;
using Project.Core.Enums;
using Project.Core.Interfaces.Persistence;
using Project.Core.Models;
using Project.Service.DTOs.Orders;
using Project.Service.Interfaces;

namespace Project.Service.Services
{
    public class OrderService : IOrderService
    {
        private readonly IUnitOfWork _unitOfWork;

        public OrderService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        private static readonly Expression<Func<Order, OrderDto>> ToDto = o => new OrderDto
        {
            OrderId = o.Id,
            ItemId = o.ItemId,
            ItemName = o.Item.ItemName,
            ItemImageUrl = o.Item.Images
                .OrderByDescending(img => img.IsPrimary).ThenBy(img => img.Id)
                .Select(img => img.ImageUrl)
                .FirstOrDefault(),
            BuyerId = o.BuyerId,
            BuyerName = o.Buyer.FullName,
            SellerId = o.SellerId,
            SellerName = o.Seller.FullName,
            Quantity = o.Quantity,
            UnitPrice = o.UnitPrice,
            TotalPrice = o.TotalPrice,
            ShippingAddress = o.ShippingAddress,
            BuyerPhone = o.BuyerPhone,
            Note = o.Note,
            Status = o.Status.ToString(),
            CreatedAt = o.CreatedAt
        };

        public async Task<OrderDto> CreateOrderAsync(string buyerId, CreateOrderDto dto)
        {
            if (dto.Quantity < 1)
                throw new ArgumentException("Số lượng mua phải từ 1 trở lên.");

            await _unitOfWork.BeginTransactionAsync();
            try
            {
                var item = await _unitOfWork.Items.GetByIdAsync(dto.ItemId);
                if (item == null)
                    throw new ArgumentException("Sản phẩm không tồn tại.");

                if (item.Status != ItemStatus.Available || item.Quantity <= 0)
                    throw new ArgumentException("Sản phẩm hiện không còn mở bán.");

                if (item.SellerId == buyerId)
                    throw new ArgumentException("Bạn không thể mua sản phẩm do chính mình đăng bán.");

                if (dto.Quantity > item.Quantity)
                    throw new ArgumentException($"Số lượng còn lại chỉ có {item.Quantity} sản phẩm.");

                var order = new Order
                {
                    ItemId = item.Id,
                    BuyerId = buyerId,
                    SellerId = item.SellerId,
                    Quantity = dto.Quantity,
                    UnitPrice = item.Price,
                    TotalPrice = item.Price * dto.Quantity,
                    ShippingAddress = dto.ShippingAddress.Trim(),
                    BuyerPhone = dto.BuyerPhone.Trim(),
                    Note = string.IsNullOrWhiteSpace(dto.Note) ? null : dto.Note.Trim(),
                    Status = OrderStatus.Pending,
                    CreatedAt = DateTime.UtcNow
                };

                item.Quantity -= dto.Quantity;
                if (item.Quantity <= 0)
                {
                    item.Quantity = 0;
                    item.Status = ItemStatus.Sold;
                }

                await _unitOfWork.Orders.AddAsync(order);
                _unitOfWork.Items.Update(item);
                await _unitOfWork.SaveChangesAsync();
                await _unitOfWork.CommitTransactionAsync();

                return await _unitOfWork.Orders
                    .BuildQuery(o => o.Id == order.Id)
                    .Select(ToDto)
                    .FirstAsync();
            }
            catch
            {
                await _unitOfWork.RollbackTransactionAsync();
                throw;
            }
        }

        public async Task<List<OrderDto>> GetMyOrdersAsync(string buyerId)
        {
            return await _unitOfWork.Orders
                .BuildQuery(o => o.BuyerId == buyerId)
                .OrderByDescending(o => o.CreatedAt)
                .Select(ToDto)
                .ToListAsync();
        }
    }
}
