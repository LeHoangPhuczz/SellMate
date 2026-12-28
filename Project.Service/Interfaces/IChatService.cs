using Project.Service.DTOs.Chat;

namespace Project.Service.Interfaces
{
    public interface IChatService
    {
        Task<List<ChatMessageDto>> GetOrderMessagesAsync(string userId, int orderId);
        Task<ChatMessageDto> SendOrderMessageAsync(string userId, int orderId, string content);
    }
}
