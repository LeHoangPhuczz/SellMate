using System.Data;
using Microsoft.EntityFrameworkCore;
using Project.Core.Enums;
using Project.Core.Interfaces.Persistence;
using Project.Core.Models;
using Project.Service.DTOs.Wallet;
using Project.Service.Interfaces;

namespace Project.Service.Services
{
    public class WalletService : IWalletService
    {
        private readonly IUnitOfWork _unitOfWork;

        public WalletService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        public async Task<decimal> GetBalanceAsync(string userId)
        {
            return await _unitOfWork.WalletTransactions
                .BuildQuery(w => w.UserId == userId)
                .SumAsync(w => (decimal?)w.Amount) ?? 0m;
        }

        public async Task<WalletOverviewDto> GetOverviewAsync(string userId)
        {
            var txs = await _unitOfWork.WalletTransactions
                .BuildQuery(w => w.UserId == userId)
                .OrderByDescending(w => w.CreatedAt)
                .ThenByDescending(w => w.Id)
                .Select(w => new WalletTxDto
                {
                    TransactionId = w.Id,
                    OrderId = w.OrderId,
                    Amount = w.Amount,
                    Type = w.Type.ToString(),
                    Note = w.Note,
                    CreatedAt = w.CreatedAt
                })
                .ToListAsync();

            decimal balance = txs.Sum(t => t.Amount);
            decimal totalIncome = txs.Where(t => t.Type == nameof(WalletTxType.OrderIncome)).Sum(t => t.Amount);
            decimal totalSpent = txs.Where(t => t.Type == nameof(WalletTxType.OrderPayment)).Sum(t => Math.Abs(t.Amount));

            return new WalletOverviewDto
            {
                Balance = balance,
                TotalIncome = totalIncome,
                TotalSpent = totalSpent,
                Transactions = txs
            };
        }

        public async Task<WalletOverviewDto> DepositAsync(string userId, DepositDto dto)
        {
            if (dto.Amount < 10000 || dto.Amount > 100000000)
                throw new ArgumentException("Số tiền nạp phải từ 10.000 đ đến 100.000.000 đ.");

            string source = string.IsNullOrWhiteSpace(dto.Source) ? "Ngân hàng liên kết" : dto.Source.Trim();

            await _unitOfWork.WalletTransactions.AddAsync(new WalletTransaction
            {
                UserId = userId,
                Amount = dto.Amount,
                Type = WalletTxType.Deposit,
                Note = $"Nạp tiền vào Ví SellMate ({source})",
                CreatedAt = DateTime.UtcNow
            });

            await _unitOfWork.SaveChangesAsync();
            return await GetOverviewAsync(userId);
        }

        public async Task<WalletOverviewDto> WithdrawAsync(string userId, WithdrawDto dto)
        {
            if (dto.Amount < 10000 || dto.Amount > 100000000)
                throw new ArgumentException("Số tiền rút phải từ 10.000 đ đến 100.000.000 đ.");

            if (string.IsNullOrWhiteSpace(dto.BankName) || string.IsNullOrWhiteSpace(dto.BankAccount))
                throw new ArgumentException("Vui lòng nhập đầy đủ ngân hàng và số tài khoản.");

            await _unitOfWork.BeginTransactionAsync(IsolationLevel.Serializable);
            try
            {
                decimal balance = await GetBalanceAsync(userId);
                if (balance < dto.Amount)
                    throw new InvalidOperationException($"Số dư khả dụng không đủ (hiện có {balance:N0} đ).");

                await _unitOfWork.WalletTransactions.AddAsync(new WalletTransaction
                {
                    UserId = userId,
                    Amount = -dto.Amount,
                    Type = WalletTxType.Withdraw,
                    Note = $"Rút tiền về {dto.BankName.Trim()} - {dto.BankAccount.Trim()}",
                    CreatedAt = DateTime.UtcNow
                });

                await _unitOfWork.SaveChangesAsync();
                await _unitOfWork.CommitTransactionAsync();
            }
            catch
            {
                await _unitOfWork.RollbackTransactionAsync();
                throw;
            }

            return await GetOverviewAsync(userId);
        }
    }
}
