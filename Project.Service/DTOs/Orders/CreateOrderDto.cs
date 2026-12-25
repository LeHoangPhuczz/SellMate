using System.ComponentModel.DataAnnotations;

namespace Project.Service.DTOs.Orders
{
    public class CreateOrderDto
    {
        [Required]
        public int ItemId { get; set; }

        [Range(1, 9999, ErrorMessage = "Số lượng mua phải từ 1 trở lên.")]
        public int Quantity { get; set; } = 1;

        [Required(ErrorMessage = "Vui lòng nhập địa chỉ nhận hàng.")]
        [MaxLength(300)]
        public string ShippingAddress { get; set; } = string.Empty;

        [Required(ErrorMessage = "Vui lòng nhập số điện thoại liên hệ.")]
        [MaxLength(20)]
        public string BuyerPhone { get; set; } = string.Empty;

        [MaxLength(500)]
        public string? Note { get; set; }
    }
}
