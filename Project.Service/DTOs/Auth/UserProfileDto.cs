using System.ComponentModel.DataAnnotations;

namespace Project.Service.DTOs.Auth
{
    public class UserProfileDto
    {
        public string UserId { get; set; } = string.Empty;
        public string FullName { get; set; } = string.Empty;
        public string Email { get; set; } = string.Empty;
        public string? PhoneNumber { get; set; }
        public string? Address { get; set; }
        public string? Bio { get; set; }
        public string? AvatarUrl { get; set; }
        public DateTime CreatedAt { get; set; }
        public decimal WalletBalance { get; set; }
        public int ActiveItemsCount { get; set; }
        public int SoldOrdersCount { get; set; }
        public int PendingSalesCount { get; set; }
        public int PurchaseOrdersCount { get; set; }
        public int FavoritesCount { get; set; }
    }

    public class UpdateProfileDto
    {
        [Required(ErrorMessage = "Vui lòng nhập họ và tên.")]
        [MaxLength(150)]
        public string FullName { get; set; } = string.Empty;

        [MaxLength(20)]
        public string? PhoneNumber { get; set; }

        [MaxLength(300)]
        public string? Address { get; set; }

        [MaxLength(500)]
        public string? Bio { get; set; }

        [MaxLength(500)]
        public string? AvatarUrl { get; set; }
    }
}
