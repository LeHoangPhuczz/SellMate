using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Project.Core.Enums;
using Project.Core.Interfaces.Persistence;
using Project.Core.Models;
using Project.Service.DTOs.Auth;
using Project.Service.Interfaces;

namespace Project.Service.Services
{
    public class AuthService : IAuthService
    {
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly RoleManager<IdentityRole> _roleManager;
        private readonly IUnitOfWork _unitOfWork;

        public AuthService(
            UserManager<ApplicationUser> userManager,
            RoleManager<IdentityRole> roleManager,
            IUnitOfWork unitOfWork)
        {
            _userManager = userManager;
            _roleManager = roleManager;
            _unitOfWork = unitOfWork;
        }

        public async Task RegisterAsync(RegisterDto dto)
        {
            string email = dto.Email.Trim();
            string phone = dto.PhoneNumber.Trim();

            if (await _userManager.FindByEmailAsync(email) != null)
                throw new ArgumentException("Email này đã được đăng ký.");

            if (await _userManager.Users.AnyAsync(u => u.PhoneNumber == phone))
                throw new ArgumentException("Số điện thoại này đã được đăng ký.");

            var user = new ApplicationUser
            {
                FullName = dto.FullName.Trim(),
                Email = email,
                UserName = email,
                PhoneNumber = phone,
                IsActive = true,
                CreatedAt = DateTime.UtcNow
            };

            // Tạo user và gán role là 2 bước lưu riêng -> bọc Transaction để lỗi giữa chừng sẽ rollback hết
            await _unitOfWork.BeginTransactionAsync();
            try
            {
                var createResult = await _userManager.CreateAsync(user, dto.Password);
                if (!createResult.Succeeded)
                    throw new ArgumentException(string.Join("; ", createResult.Errors.Select(e => e.Description)));

                if (!await _roleManager.RoleExistsAsync("User"))
                    await _roleManager.CreateAsync(new IdentityRole("User"));

                var roleResult = await _userManager.AddToRoleAsync(user, "User");
                if (!roleResult.Succeeded)
                    throw new ArgumentException(string.Join("; ", roleResult.Errors.Select(e => e.Description)));

                await _unitOfWork.CommitTransactionAsync();
            }
            catch
            {
                await _unitOfWork.RollbackTransactionAsync();
                throw;
            }
        }

        public async Task<LoginResult> LoginAsync(string email, string password)
        {
            var user = await _userManager.FindByEmailAsync(email.Trim());
            if (user == null)
                return new LoginResult { Status = LoginStatus.InvalidCredentials };

            if (!user.IsActive)
                return new LoginResult { Status = LoginStatus.InActive };

            if (await _userManager.IsLockedOutAsync(user))
                return new LoginResult { Status = LoginStatus.TemporarilyLocked, LockoutEnd = user.LockoutEnd };

            bool ok = await _userManager.CheckPasswordAsync(user, password);
            if (!ok)
            {
                await _userManager.AccessFailedAsync(user);
                if (await _userManager.IsLockedOutAsync(user))
                    return new LoginResult { Status = LoginStatus.TemporarilyLocked, LockoutEnd = user.LockoutEnd };

                return new LoginResult { Status = LoginStatus.InvalidCredentials };
            }

            await _userManager.ResetAccessFailedCountAsync(user);
            var roles = await _userManager.GetRolesAsync(user);

            return new LoginResult
            {
                Status = LoginStatus.Success,
                User = new AuthenticatedUser
                {
                    Id = user.Id,
                    FullName = user.FullName,
                    Email = user.Email ?? string.Empty,
                    RoleName = roles.FirstOrDefault() ?? "User"
                }
            };
        }

        public async Task<UserProfileDto?> GetProfileAsync(string userId)
        {
            var user = await _userManager.FindByIdAsync(userId);
            if (user == null)
                return null;

            var balance = await _unitOfWork.WalletTransactions
                .BuildQuery(w => w.UserId == userId)
                .SumAsync(w => (decimal?)w.Amount) ?? 0m;

            var activeItems = await _unitOfWork.Items
                .BuildQuery(i => i.SellerId == userId && i.Status == ItemStatus.Available)
                .CountAsync();

            var soldOrders = await _unitOfWork.Orders
                .BuildQuery(o => o.SellerId == userId && o.Status == OrderStatus.Completed)
                .CountAsync();

            var pendingSales = await _unitOfWork.Orders
                .BuildQuery(o => o.SellerId == userId &&
                    (o.Status == OrderStatus.Pending || o.Status == OrderStatus.Confirmed))
                .CountAsync();

            var purchaseOrders = await _unitOfWork.Orders
                .BuildQuery(o => o.BuyerId == userId)
                .CountAsync();

            var favoritesCount = await _unitOfWork.Favorites
                .BuildQuery(f => f.UserId == userId)
                .CountAsync();

            return new UserProfileDto
            {
                UserId = user.Id,
                FullName = user.FullName,
                Email = user.Email ?? string.Empty,
                PhoneNumber = user.PhoneNumber,
                Address = user.Adress,
                Bio = user.Bio,
                AvatarUrl = user.AvatarUrl,
                CreatedAt = user.CreatedAt,
                WalletBalance = balance,
                ActiveItemsCount = activeItems,
                SoldOrdersCount = soldOrders,
                PendingSalesCount = pendingSales,
                PurchaseOrdersCount = purchaseOrders,
                FavoritesCount = favoritesCount
            };
        }

        public async Task<UserProfileDto> UpdateProfileAsync(string userId, UpdateProfileDto dto)
        {
            var user = await _userManager.FindByIdAsync(userId)
                ?? throw new ArgumentException("Không tìm thấy tài khoản.");

            if (string.IsNullOrWhiteSpace(dto.FullName))
                throw new ArgumentException("Vui lòng nhập họ và tên.");

            if (!string.IsNullOrWhiteSpace(dto.PhoneNumber))
            {
                var phone = dto.PhoneNumber.Trim();
                bool duplicatePhone = await _userManager.Users
                    .AnyAsync(u => u.Id != userId && u.PhoneNumber == phone);
                if (duplicatePhone)
                    throw new ArgumentException("Số điện thoại này đã được dùng bởi tài khoản khác.");

                user.PhoneNumber = phone;
            }

            user.FullName = dto.FullName.Trim();
            user.Adress = string.IsNullOrWhiteSpace(dto.Address) ? null : dto.Address.Trim();
            user.Bio = string.IsNullOrWhiteSpace(dto.Bio) ? null : dto.Bio.Trim();
            if (!string.IsNullOrWhiteSpace(dto.AvatarUrl))
                user.AvatarUrl = dto.AvatarUrl.Trim();

            var res = await _userManager.UpdateAsync(user);
            if (!res.Succeeded)
                throw new ArgumentException(string.Join("; ", res.Errors.Select(e => e.Description)));

            return (await GetProfileAsync(userId))!;
        }

        public async Task ChangePasswordAsync(string userId, ChangePasswordDto dto)
        {
            var user = await _userManager.FindByIdAsync(userId)
                ?? throw new ArgumentException("Không tìm thấy tài khoản.");

            var result = await _userManager.ChangePasswordAsync(user, dto.CurrentPassword, dto.NewPassword);
            if (!result.Succeeded)
            {
                var err = string.Join("; ", result.Errors.Select(e => e.Description));
                throw new ArgumentException($"Đổi mật khẩu thất bại: {err}");
            }
        }
    }
}
