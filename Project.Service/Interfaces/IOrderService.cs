using Project.Service.DTOs.Orders;

namespace Project.Service.Interfaces
{
    public interface IOrderService
    {
        Task<OrderDto> CreateOrderAsync(string buyerId, CreateOrderDto dto);
        Task<List<OrderDto>> CheckoutCartAsync(string buyerId, CheckoutCartDto dto);
        Task<List<OrderDto>> GetMyOrdersAsync(string buyerId);
        Task<List<OrderDto>> GetMySalesAsync(string sellerId);
        Task<OrderDto> ConfirmOrderAsync(string sellerId, int orderId);
        Task<OrderDto> ShipOrderAsync(string sellerId, int orderId);
        Task<OrderDto> CompleteOrderAsync(string buyerId, int orderId);
        Task<OrderDto> CancelOrderAsync(string actorUserId, int orderId, string? reason);
    }
}
