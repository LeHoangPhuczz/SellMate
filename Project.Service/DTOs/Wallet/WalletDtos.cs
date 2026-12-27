using System.ComponentModel.DataAnnotations;

namespace Project.Service.DTOs.Wallet
{
    public class WalletTxDto
    {
        public int TransactionId { get; set; }
        public int? OrderId { get; set; }
        public decimal Amount { get; set; }
        public string Type { get; set; } = string.Empty;
        public string? Note { get; set; }
        public DateTime CreatedAt { get; set; }
    }

    public class WalletOverviewDto
    {
        public decimal Balance { get; set; }
        public decimal TotalIncome { get; set; }
        public decimal TotalSpent { get; set; }
        public List<WalletTxDto> Transactions { get; set; } = new();
    }

    public class DepositDto
    {
        [Range(10000, 100000000, ErrorMessage = "Số tiền nạp từ 10.000 đ đến 100.000.000 đ.")]
        public decimal Amount { get; set; }

        [MaxLength(200)]
        public string? Source { get; set; }
    }

    public class WithdrawDto
    {
        [Range(10000, 100000000, ErrorMessage = "Số tiền rút từ 10.000 đ đến 100.000.000 đ.")]
        public decimal Amount { get; set; }

        [Required(ErrorMessage = "Vui lòng nhập tên ngân hàng.")]
        [MaxLength(100)]
        public string BankName { get; set; } = string.Empty;

        [Required(ErrorMessage = "Vui lòng nhập số tài khoản nhận tiền.")]
        [MaxLength(50)]
        public string BankAccount { get; set; } = string.Empty;
    }
}
