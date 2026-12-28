namespace Project.Core.ViewModels
{
    public class AdminUserViewModel
    {
        public string UserId { get; set; } = string.Empty;
        public string FullName { get; set; } = string.Empty;
        public string Email { get; set; } = string.Empty;
        public string? PhoneNumber { get; set; }
        public string RoleName { get; set; } = "User";
        public bool IsActive { get; set; }
        public decimal WalletBalance { get; set; }
        public int ItemCount { get; set; }
        public int BuyOrderCount { get; set; }
        public int SellOrderCount { get; set; }
        public DateTime CreatedAt { get; set; }
    }
}
