using Project.Core.Enums;

namespace Project.Core.Models
{
    public class WalletTransaction : BaseEntity
    {
        public string UserId { get; set; } = string.Empty;

        public int? OrderId { get; set; }

        /// <summary>
        /// Số tiền có dấu: dương (+) khi nạp tiền / nhận tiền bán / hoàn tiền; âm (-) khi rút tiền / thanh toán đơn.
        /// </summary>
        public decimal Amount { get; set; }

        public WalletTxType Type { get; set; }

        public string? Note { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public ApplicationUser User { get; set; } = null!;

        public Order? Order { get; set; }
    }
}
