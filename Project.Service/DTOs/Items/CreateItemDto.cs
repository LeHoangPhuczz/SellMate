using System.ComponentModel.DataAnnotations;
using Project.Core.Enums;

namespace Project.Service.DTOs.Items
{
    public class CreateItemDto
    {
        [Required(ErrorMessage = "Vui lòng nhập tên sản phẩm.")]
        [MaxLength(200)]
        public string ItemName { get; set; } = string.Empty;

        [MaxLength(60)]
        public string? Brand { get; set; }

        public string? Description { get; set; }

        [MaxLength(1000)]
        public string? KnownDefects { get; set; }

        [Range(1000, 10000000000, ErrorMessage = "Giá bán phải lớn hơn hoặc bằng 1.000 đ.")]
        public decimal Price { get; set; }

        public decimal? OriginalPrice { get; set; }

        public bool IsNegotiable { get; set; } = true;

        [Range(1, 9999, ErrorMessage = "Số lượng phải từ 1 trở lên.")]
        public int Quantity { get; set; } = 1;

        public ItemCondition Condition { get; set; } = ItemCondition.LikeNew;

        [MaxLength(50)]
        public string? Province { get; set; }

        [MaxLength(100)]
        public string? Area { get; set; }

        [Required(ErrorMessage = "Vui lòng chọn danh mục.")]
        public int CategoryId { get; set; }

        [MaxLength(500)]
        public string? ImageUrl { get; set; }
    }
}
