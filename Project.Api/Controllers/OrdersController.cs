using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Project.Service.DTOs.Orders;
using Project.Service.Interfaces;

namespace Project.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    [Authorize]
    public class OrdersController : ControllerBase
    {
        private readonly IOrderService _orderService;

        public OrdersController(IOrderService orderService)
        {
            _orderService = orderService;
        }

        // POST: api/orders
        [HttpPost]
        public async Task<IActionResult> Create([FromBody] CreateOrderDto dto)
        {
            var buyerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(buyerId))
                return Unauthorized();

            try
            {
                var order = await _orderService.CreateOrderAsync(buyerId, dto);
                return Ok(order);
            }
            catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
            {
                return BadRequest(ex.Message);
            }
        }

        // POST: api/orders/checkout
        [HttpPost("checkout")]
        public async Task<IActionResult> CheckoutCart([FromBody] CheckoutCartDto dto)
        {
            var buyerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(buyerId))
                return Unauthorized();

            try
            {
                var orders = await _orderService.CheckoutCartAsync(buyerId, dto);
                return Ok(orders);
            }
            catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
            {
                return BadRequest(ex.Message);
            }
        }

        // GET: api/orders/my (Đơn tôi mua)
        [HttpGet("my")]
        public async Task<IActionResult> GetMyOrders()
        {
            var buyerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(buyerId))
                return Unauthorized();

            return Ok(await _orderService.GetMyOrdersAsync(buyerId));
        }

        // GET: api/orders/my-sales (Đơn khách đặt mua sản phẩm của tôi)
        [HttpGet("my-sales")]
        public async Task<IActionResult> GetMySales()
        {
            var sellerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(sellerId))
                return Unauthorized();

            return Ok(await _orderService.GetMySalesAsync(sellerId));
        }

        // POST: api/orders/5/confirm
        [HttpPost("{id:int}/confirm")]
        public async Task<IActionResult> Confirm(int id)
        {
            var sellerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(sellerId))
                return Unauthorized();

            try
            {
                return Ok(await _orderService.ConfirmOrderAsync(sellerId, id));
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
            {
                return BadRequest(ex.Message);
            }
        }

        // POST: api/orders/5/ship
        [HttpPost("{id:int}/ship")]
        public async Task<IActionResult> Ship(int id)
        {
            var sellerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(sellerId))
                return Unauthorized();

            try
            {
                return Ok(await _orderService.ShipOrderAsync(sellerId, id));
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
            {
                return BadRequest(ex.Message);
            }
        }

        // POST: api/orders/5/complete
        [HttpPost("{id:int}/complete")]
        public async Task<IActionResult> Complete(int id)
        {
            var buyerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(buyerId))
                return Unauthorized();

            try
            {
                return Ok(await _orderService.CompleteOrderAsync(buyerId, id));
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
            {
                return BadRequest(ex.Message);
            }
        }

        // POST: api/orders/5/cancel
        [HttpPost("{id:int}/cancel")]
        public async Task<IActionResult> Cancel(int id, [FromBody] CancelOrderDto? dto = null)
        {
            var actorId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(actorId))
                return Unauthorized();

            try
            {
                return Ok(await _orderService.CancelOrderAsync(actorId, id, dto?.Reason));
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
            {
                return BadRequest(ex.Message);
            }
        }
    }
}
