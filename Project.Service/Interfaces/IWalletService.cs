using Project.Service.DTOs.Wallet;

namespace Project.Service.Interfaces
{
    public interface IWalletService
    {
        Task<decimal> GetBalanceAsync(string userId);
        Task<WalletOverviewDto> GetOverviewAsync(string userId);
        Task<WalletOverviewDto> DepositAsync(string userId, DepositDto dto);
        Task<WalletOverviewDto> WithdrawAsync(string userId, WithdrawDto dto);
    }
}
