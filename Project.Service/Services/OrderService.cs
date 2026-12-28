using System.Data;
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
        private readonly INotificationService _notificationService;

        public OrderService(IUnitOfWork unitOfWork, INotificationService notificationService)
        {
            _unitOfWork = unitOfWork;
            _notificationService = notificationService;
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
            SellerPhone = o.Seller.PhoneNumber,
            Quantity = o.Quantity,
            UnitPrice = o.UnitPrice,
            TotalPrice = o.TotalPrice,
            PaymentMethod = o.PaymentMethod.ToString(),
            IsPaid = o.IsPaid,
            ShippingAddress = o.ShippingAddress,
            BuyerPhone = o.BuyerPhone,
            Note = o.Note,
            CancelReason = o.CancelReason,
            Status = o.Status.ToString(),
            CreatedAt = o.CreatedAt,
            ConfirmedAt = o.ConfirmedAt,
            ShippedAt = o.ShippedAt,
            CompletedAt = o.CompletedAt,
            CancelledAt = o.CancelledAt
        };

        public async Task<OrderDto> CreateOrderAsync(string buyerId, CreateOrderDto dto)
        {
            var checkoutDto = new CheckoutCartDto
            {
                Items = new List<CartCheckoutItemDto>
                {
                    new() { ItemId = dto.ItemId, Quantity = dto.Quantity }
                },
                ShippingAddress = dto.ShippingAddress,
                BuyerPhone = dto.BuyerPhone,
                Note = dto.Note,
                PaymentMethod = dto.PaymentMethod
            };

            var created = await CheckoutCartAsync(buyerId, checkoutDto);
            return created.First();
        }

        public async Task<List<OrderDto>> CheckoutCartAsync(string buyerId, CheckoutCartDto dto)
        {
            if (dto.Items == null || dto.Items.Count == 0)
                throw new ArgumentException("Giỏ hàng đang trống.");

            if (string.IsNullOrWhiteSpace(dto.ShippingAddress))
                throw new ArgumentException("Vui lòng nhập địa chỉ nhận hàng.");

            if (string.IsNullOrWhiteSpace(dto.BuyerPhone))
                throw new ArgumentException("Vui lòng nhập số điện thoại nhận hàng.");

            // Gộp các dòng trùng itemId nếu có
            var grouped = dto.Items
                .GroupBy(x => x.ItemId)
                .Select(g => new { ItemId = g.Key, Quantity = g.Sum(x => x.Quantity) })
                .ToList();

            if (grouped.Any(g => g.Quantity < 1))
                throw new ArgumentException("Số lượng mua phải từ 1 trở lên.");

            await _unitOfWork.BeginTransactionAsync(IsolationLevel.Serializable);
            try
            {
                var itemIds = grouped.Select(g => g.ItemId).ToList();
                var trackedItems = await _unitOfWork.Items.GetByIdsAsync(itemIds);
                var itemMap = trackedItems.ToDictionary(i => i.Id);

                decimal grandTotal = 0m;
                foreach (var line in grouped)
                {
                    if (!itemMap.TryGetValue(line.ItemId, out var item))
                        throw new ArgumentException("Có sản phẩm trong đơn không còn tồn tại.");

                    if (item.Status != ItemStatus.Available || item.Quantity <= 0)
                        throw new ArgumentException($"Sản phẩm '{item.ItemName}' hiện không còn mở bán.");

                    if (item.SellerId == buyerId)
                        throw new ArgumentException($"Bạn không thể tự mua sản phẩm '{item.ItemName}' của chính mình.");

                    if (line.Quantity > item.Quantity)
                        throw new ArgumentException($"Sản phẩm '{item.ItemName}' chỉ còn {item.Quantity} cái.");

                    grandTotal += item.Price * line.Quantity;
                }

                if (dto.PaymentMethod == PaymentMethod.Wallet)
                {
                    var balance = await _unitOfWork.WalletTransactions
                        .BuildQuery(w => w.UserId == buyerId)
                        .SumAsync(w => (decimal?)w.Amount) ?? 0m;

                    if (balance < grandTotal)
                        throw new InvalidOperationException(
                            $"Số dư Ví SellMate không đủ (cần {grandTotal:N0} đ, hiện có {balance:N0} đ). Vui lòng nạp thêm hoặc chọn COD.");
                }

                var now = DateTime.UtcNow;
                var createdOrders = new List<Order>();

                foreach (var line in grouped)
                {
                    var item = itemMap[line.ItemId];
                    decimal lineTotal = item.Price * line.Quantity;

                    var order = new Order
                    {
                        ItemId = item.Id,
                        BuyerId = buyerId,
                        SellerId = item.SellerId,
                        Quantity = line.Quantity,
                        UnitPrice = item.Price,
                        TotalPrice = lineTotal,
                        PaymentMethod = dto.PaymentMethod,
                        IsPaid = dto.PaymentMethod == PaymentMethod.Wallet,
                        ShippingAddress = dto.ShippingAddress.Trim(),
                        BuyerPhone = dto.BuyerPhone.Trim(),
                        Note = string.IsNullOrWhiteSpace(dto.Note) ? null : dto.Note.Trim(),
                        Status = OrderStatus.Pending,
                        CreatedAt = now
                    };

                    item.Quantity -= line.Quantity;
                    if (item.Quantity <= 0)
                    {
                        item.Quantity = 0;
                        item.Status = ItemStatus.Sold;
                    }

                    await _unitOfWork.Orders.AddAsync(order);
                    _unitOfWork.Items.Update(item);
                    createdOrders.Add(order);
                }

                await _unitOfWork.SaveChangesAsync();

                foreach (var order in createdOrders)
                {
                    if (dto.PaymentMethod == PaymentMethod.Wallet)
                    {
                        await _unitOfWork.WalletTransactions.AddAsync(new WalletTransaction
                        {
                            UserId = buyerId,
                            OrderId = order.Id,
                            Amount = -order.TotalPrice,
                            Type = WalletTxType.OrderPayment,
                            Note = $"Thanh toán đơn mua #{order.Id}",
                            CreatedAt = now
                        });
                    }

                    await _notificationService.AddAsync(
                        order.SellerId,
                        $"Có đơn đặt mua mới #{order.Id}",
                        $"Khách vừa đặt mua x{order.Quantity} sản phẩm với tổng {order.TotalPrice:N0} đ.",
                        "Order",
                        order.Id);
                }
                await _unitOfWork.SaveChangesAsync();

                await _unitOfWork.CommitTransactionAsync();

                var newIds = createdOrders.Select(o => o.Id).ToList();
                var list = await _unitOfWork.Orders
                    .BuildQuery(o => newIds.Contains(o.Id))
                    .OrderByDescending(o => o.Id)
                    .Select(ToDto)
                    .ToListAsync();

                return list;
            }
            catch
            {
                await _unitOfWork.RollbackTransactionAsync();
                throw;
            }
        }

        public async Task<List<OrderDto>> GetMyOrdersAsync(string buyerId)
        {
            var list = await _unitOfWork.Orders
                .BuildQuery(o => o.BuyerId == buyerId)
                .OrderByDescending(o => o.CreatedAt)
                .Select(ToDto)
                .ToListAsync();

            if (list.Count > 0)
            {
                var orderIds = list.Select(o => o.OrderId).ToList();
                var reviewedOrderIds = await _unitOfWork.Reviews
                    .BuildQuery(r => r.ReviewerId == buyerId && orderIds.Contains(r.OrderId))
                    .Select(r => r.OrderId)
                    .ToListAsync();
                var set = reviewedOrderIds.ToHashSet();
                foreach (var o in list)
                    o.HasReviewed = set.Contains(o.OrderId);
            }

            return list;
        }

        public async Task<List<OrderDto>> GetMySalesAsync(string sellerId)
        {
            return await _unitOfWork.Orders
                .BuildQuery(o => o.SellerId == sellerId)
                .OrderByDescending(o => o.CreatedAt)
                .Select(ToDto)
                .ToListAsync();
        }

        public async Task<OrderDto> ConfirmOrderAsync(string sellerId, int orderId)
        {
            var order = await _unitOfWork.Orders.GetByIdAsync(orderId)
                ?? throw new ArgumentException("Đơn hàng không tồn tại.");

            if (order.SellerId != sellerId)
                throw new UnauthorizedAccessException("Chỉ người bán mới được xác nhận đơn hàng này.");

            if (order.Status != OrderStatus.Pending)
                throw new InvalidOperationException("Chỉ có thể xác nhận đơn hàng đang ở trạng thái Chờ xác nhận.");

            order.Status = OrderStatus.Confirmed;
            order.ConfirmedAt = DateTime.UtcNow;
            _unitOfWork.Orders.Update(order);
            await _notificationService.AddAsync(
                order.BuyerId,
                $"Đơn #{order.Id} đã được xác nhận",
                "Người bán đã xác nhận đơn hàng và đang chuẩn bị giao cho bạn.",
                "Order",
                order.Id);
            await _unitOfWork.SaveChangesAsync();

            return await GetDtoByIdAsync(order.Id);
        }

        public async Task<OrderDto> ShipOrderAsync(string sellerId, int orderId)
        {
            var order = await _unitOfWork.Orders.GetByIdAsync(orderId)
                ?? throw new ArgumentException("Đơn hàng không tồn tại.");

            if (order.SellerId != sellerId)
                throw new UnauthorizedAccessException("Chỉ người bán mới được cập nhật giao hàng.");

            if (order.Status != OrderStatus.Confirmed && order.Status != OrderStatus.Pending)
                throw new InvalidOperationException("Đơn hàng không ở trạng thái có thể giao.");

            var now = DateTime.UtcNow;
            order.ConfirmedAt ??= now;
            order.ShippedAt = now;
            order.Status = OrderStatus.Shipping;
            _unitOfWork.Orders.Update(order);
            await _notificationService.AddAsync(
                order.BuyerId,
                $"Đơn #{order.Id} đang được giao",
                "Người bán đã bắt đầu giao hàng. Khi nhận được đồ hãy bấm 'Đã nhận hàng'.",
                "Order",
                order.Id);
            await _unitOfWork.SaveChangesAsync();

            return await GetDtoByIdAsync(order.Id);
        }

        public async Task<OrderDto> CompleteOrderAsync(string buyerId, int orderId)
        {
            await _unitOfWork.BeginTransactionAsync(IsolationLevel.Serializable);
            try
            {
                var order = await _unitOfWork.Orders.GetByIdAsync(orderId)
                    ?? throw new ArgumentException("Đơn hàng không tồn tại.");

                if (order.BuyerId != buyerId)
                    throw new UnauthorizedAccessException("Chỉ người mua mới được xác nhận đã nhận hàng.");

                if (order.Status != OrderStatus.Shipping && order.Status != OrderStatus.Confirmed)
                    throw new InvalidOperationException("Đơn hàng chưa được người bán xác nhận hoặc giao hàng.");

                var now = DateTime.UtcNow;
                order.Status = OrderStatus.Completed;
                order.IsPaid = true;
                order.CompletedAt = now;
                _unitOfWork.Orders.Update(order);

                // Cộng doanh thu đơn hàng vào Ví SellMate của người bán
                await _unitOfWork.WalletTransactions.AddAsync(new WalletTransaction
                {
                    UserId = order.SellerId,
                    OrderId = order.Id,
                    Amount = order.TotalPrice,
                    Type = WalletTxType.OrderIncome,
                    Note = $"Tiền bán hàng từ đơn #{order.Id}",
                    CreatedAt = now
                });

                await _notificationService.AddAsync(
                    order.SellerId,
                    $"Đơn #{order.Id} đã hoàn tất",
                    $"Người mua đã xác nhận nhận hàng. +{order.TotalPrice:N0} đ đã được cộng vào Ví SellMate của bạn.",
                    "Order",
                    order.Id);

                await _unitOfWork.SaveChangesAsync();
                await _unitOfWork.CommitTransactionAsync();

                return await GetDtoByIdAsync(order.Id);
            }
            catch
            {
                await _unitOfWork.RollbackTransactionAsync();
                throw;
            }
        }

        public async Task<OrderDto> CancelOrderAsync(string actorUserId, int orderId, string? reason)
        {
            await _unitOfWork.BeginTransactionAsync(IsolationLevel.Serializable);
            try
            {
                var order = await _unitOfWork.Orders.GetByIdAsync(orderId)
                    ?? throw new ArgumentException("Đơn hàng không tồn tại.");

                bool isBuyer = order.BuyerId == actorUserId;
                bool isSeller = order.SellerId == actorUserId;
                if (!isBuyer && !isSeller)
                    throw new UnauthorizedAccessException("Bạn không có quyền hủy đơn hàng này.");

                if (isBuyer && order.Status != OrderStatus.Pending)
                    throw new InvalidOperationException("Người mua chỉ có thể hủy khi đơn đang Chờ xác nhận.");

                if (isSeller && order.Status != OrderStatus.Pending && order.Status != OrderStatus.Confirmed)
                    throw new InvalidOperationException("Không thể hủy đơn hàng đã giao hoặc đã hoàn tất.");

                var now = DateTime.UtcNow;
                order.Status = OrderStatus.Cancelled;
                order.CancelledAt = now;
                order.CancelReason = string.IsNullOrWhiteSpace(reason)
                    ? (isBuyer ? "Người mua hủy đơn" : "Người bán từ chối / hết hàng")
                    : reason.Trim();

                // Hoàn lại số lượng tồn kho cho sản phẩm
                var item = await _unitOfWork.Items.GetByIdAsync(order.ItemId);
                if (item != null)
                {
                    item.Quantity += order.Quantity;
                    if (item.Status == ItemStatus.Sold && item.Quantity > 0)
                        item.Status = ItemStatus.Available;
                    _unitOfWork.Items.Update(item);
                }

                // Hoàn tiền về Ví người mua nếu đơn đã thanh toán bằng Ví
                if (order.PaymentMethod == PaymentMethod.Wallet && order.IsPaid)
                {
                    order.IsPaid = false;
                    await _unitOfWork.WalletTransactions.AddAsync(new WalletTransaction
                    {
                        UserId = order.BuyerId,
                        OrderId = order.Id,
                        Amount = order.TotalPrice,
                        Type = WalletTxType.OrderRefund,
                        Note = $"Hoàn tiền đơn hủy #{order.Id}",
                        CreatedAt = now
                    });
                }

                _unitOfWork.Orders.Update(order);
                string notifyTarget = isBuyer ? order.SellerId : order.BuyerId;
                await _notificationService.AddAsync(
                    notifyTarget,
                    $"Đơn #{order.Id} đã bị hủy",
                    $"Lý do: {order.CancelReason}",
                    "Order",
                    order.Id);
                await _unitOfWork.SaveChangesAsync();
                await _unitOfWork.CommitTransactionAsync();

                return await GetDtoByIdAsync(order.Id);
            }
            catch
            {
                await _unitOfWork.RollbackTransactionAsync();
                throw;
            }
        }

        private async Task<OrderDto> GetDtoByIdAsync(int orderId)
        {
            var dto = await _unitOfWork.Orders
                .BuildQuery(o => o.Id == orderId)
                .Select(ToDto)
                .FirstAsync();

            dto.HasReviewed = await _unitOfWork.Reviews
                .BuildQuery(r => r.OrderId == orderId)
                .AnyAsync();

            return dto;
        }
    }
}
