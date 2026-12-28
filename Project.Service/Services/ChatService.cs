using Microsoft.EntityFrameworkCore;
using Project.Core.Interfaces.Persistence;
using Project.Core.Models;
using Project.Service.DTOs.Chat;
using Project.Service.Interfaces;

namespace Project.Service.Services
{
    public class ChatService : IChatService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly INotificationService _notificationService;

        public ChatService(IUnitOfWork unitOfWork, INotificationService notificationService)
        {
            _unitOfWork = unitOfWork;
            _notificationService = notificationService;
        }

        public async Task<List<ChatMessageDto>> GetOrderMessagesAsync(string userId, int orderId)
        {
            var order = await _unitOfWork.Orders
                .BuildQuery(o => o.Id == orderId)
                .Select(o => new { o.BuyerId, o.SellerId })
                .FirstOrDefaultAsync()
                ?? throw new ArgumentException("Đơn hàng không tồn tại.");

            if (order.BuyerId != userId && order.SellerId != userId)
                throw new UnauthorizedAccessException("Bạn không thuộc đơn hàng này.");

            return await _unitOfWork.ChatMessages
                .BuildQuery(c => c.OrderId == orderId)
                .OrderBy(c => c.CreatedAt)
                .Select(c => new ChatMessageDto
                {
                    MessageId = c.Id,
                    OrderId = c.OrderId,
                    SenderId = c.SenderId,
                    SenderName = c.Sender.FullName,
                    Content = c.Content,
                    CreatedAt = c.CreatedAt
                })
                .ToListAsync();
        }

        public async Task<ChatMessageDto> SendOrderMessageAsync(string userId, int orderId, string content)
        {
            if (string.IsNullOrWhiteSpace(content))
                throw new ArgumentException("Vui lòng nhập nội dung tin nhắn.");

            var order = await _unitOfWork.Orders
                .BuildQuery(o => o.Id == orderId)
                .Select(o => new { o.Id, o.BuyerId, o.SellerId, ItemName = o.Item.ItemName })
                .FirstOrDefaultAsync()
                ?? throw new ArgumentException("Đơn hàng không tồn tại.");

            if (order.BuyerId != userId && order.SellerId != userId)
                throw new UnauthorizedAccessException("Bạn không thuộc đơn hàng này.");

            var msg = new ChatMessage
            {
                OrderId = orderId,
                SenderId = userId,
                Content = content.Trim(),
                CreatedAt = DateTime.UtcNow
            };

            string receiverId = order.BuyerId == userId ? order.SellerId : order.BuyerId;
            await _unitOfWork.ChatMessages.AddAsync(msg);
            await _notificationService.AddAsync(
                receiverId,
                $"Tin nhắn mới ở đơn #{orderId}",
                $"Về sản phẩm '{order.ItemName}': {msg.Content}",
                "Order",
                orderId);

            await _unitOfWork.SaveChangesAsync();

            return await _unitOfWork.ChatMessages
                .BuildQuery(c => c.Id == msg.Id)
                .Select(c => new ChatMessageDto
                {
                    MessageId = c.Id,
                    OrderId = c.OrderId,
                    SenderId = c.SenderId,
                    SenderName = c.Sender.FullName,
                    Content = c.Content,
                    CreatedAt = c.CreatedAt
                })
                .FirstAsync();
        }
    }
}
