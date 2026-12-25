using Project.Service.DTOs.Orders;

namespace Project.Service.Interfaces
{
    public interface IOrderService
    {
        Task<OrderDto> CreateOrderAsync(string buyerId, CreateOrderDto dto);
        Task<List<OrderDto>> GetMyOrdersAsync(string buyerId);
    }
}
