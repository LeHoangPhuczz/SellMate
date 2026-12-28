using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Project.Core.Enums;
using Project.Core.Interfaces.Persistence;
using Project.Core.Models;
using Project.Core.ViewModels;
using Project.Service.Interfaces;

namespace Project.Service.Services
{
    public class AdminService : IAdminService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly INotificationService _notificationService;

        public AdminService(
            IUnitOfWork unitOfWork,
            UserManager<ApplicationUser> userManager,
            INotificationService notificationService)
        {
            _unitOfWork = unitOfWork;
            _userManager = userManager;
            _notificationService = notificationService;
        }

        private static string ItemStatusText(ItemStatus s) => s switch
        {
            ItemStatus.Available => "Đang mở bán",
            ItemStatus.Sold => "Đã bán hết",
            ItemStatus.Hidden => "Đang ẩn",
            ItemStatus.PendingApproval => "Chờ duyệt",
            ItemStatus.Rejected => "Từ chối",
            _ => s.ToString()
        };

        private static string ConditionText(ItemCondition c) => c switch
        {
            ItemCondition.New => "Mới 100%",
            ItemCondition.LikeNew => "Như mới",
            ItemCondition.Good => "Tốt",
            ItemCondition.Fair => "Khá",
            ItemCondition.Damaged => "Hư hỏng nhẹ",
            _ => c.ToString()
        };

        private static string OrderStatusText(OrderStatus s) => s switch
        {
            OrderStatus.Pending => "Chờ xác nhận",
            OrderStatus.Confirmed => "Đã xác nhận",
            OrderStatus.Shipping => "Đang giao hàng",
            OrderStatus.Completed => "Hoàn tất",
            OrderStatus.Cancelled => "Đã hủy",
            _ => s.ToString()
        };

        public async Task<AdminDashboardViewModel> GetDashboardAsync()
        {
            var totalUsers = await _userManager.Users.CountAsync();
            var activeItems = await _unitOfWork.Items.BuildQuery(i => i.Status == ItemStatus.Available).CountAsync();
            var pendingItems = await _unitOfWork.Items.BuildQuery(i => i.Status == ItemStatus.PendingApproval).CountAsync();
            var totalOrders = await _unitOfWork.Orders.BuildQuery(_ => true).CountAsync();
            var completedOrders = await _unitOfWork.Orders.BuildQuery(o => o.Status == OrderStatus.Completed).CountAsync();
            var totalGmv = await _unitOfWork.Orders
                .BuildQuery(o => o.Status == OrderStatus.Completed)
                .SumAsync(o => (decimal?)o.TotalPrice) ?? 0m;

            // Thống kê 6 tháng gần nhất
            var now = DateTime.UtcNow;
            var sixMonthsAgo = new DateTime(now.Year, now.Month, 1).AddMonths(-5);
            var recentCompleted = await _unitOfWork.Orders
                .BuildQuery(o => o.Status == OrderStatus.Completed && o.CreatedAt >= sixMonthsAgo)
                .Select(o => new { o.CreatedAt, o.TotalPrice })
                .ToListAsync();

            var monthly = new List<MonthlySalesPoint>();
            for (int m = 5; m >= 0; m--)
            {
                var d = now.AddMonths(-m);
                var bucket = recentCompleted.Where(x => x.CreatedAt.Year == d.Year && x.CreatedAt.Month == d.Month).ToList();
                monthly.Add(new MonthlySalesPoint
                {
                    MonthLabel = $"{d.Month:00}/{d.Year}",
                    Revenue = bucket.Sum(x => x.TotalPrice),
                    OrderCount = bucket.Count
                });
            }

            var recentOrders = (await SearchOrdersAsync()).Take(6).ToList();
            var pendingList = (await SearchItemsAsync(null, nameof(ItemStatus.PendingApproval))).Take(6).ToList();

            return new AdminDashboardViewModel
            {
                TotalUsers = totalUsers,
                ActiveItems = activeItems,
                PendingItems = pendingItems,
                TotalOrders = totalOrders,
                CompletedOrders = completedOrders,
                TotalGmv = totalGmv,
                MonthlySales = monthly,
                RecentOrders = recentOrders,
                PendingApprovalItems = pendingList
            };
        }

        public async Task<List<AdminItemViewModel>> SearchItemsAsync(string? search = null, string? status = null)
        {
            var query = _unitOfWork.Items.BuildQuery(_ => true);

            if (!string.IsNullOrWhiteSpace(status) && Enum.TryParse<ItemStatus>(status, true, out var st))
                query = query.Where(i => i.Status == st);

            if (!string.IsNullOrWhiteSpace(search))
            {
                var kw = search.Trim();
                query = query.Where(i =>
                    i.ItemName.Contains(kw) ||
                    (i.Brand != null && i.Brand.Contains(kw)) ||
                    i.Seller.FullName.Contains(kw));
            }

            var raw = await query
                .OrderByDescending(i => i.CreatedAt)
                .Select(i => new
                {
                    i.Id,
                    i.ItemName,
                    i.Brand,
                    CategoryName = i.Category.CategoryName,
                    SellerName = i.Seller.FullName,
                    SellerEmail = i.Seller.Email,
                    i.Price,
                    i.Quantity,
                    i.Condition,
                    i.Status,
                    i.RejectionReason,
                    i.Province,
                    ImageUrl = i.Images.OrderByDescending(x => x.IsPrimary).ThenBy(x => x.Id).Select(x => x.ImageUrl).FirstOrDefault(),
                    i.CreatedAt
                })
                .ToListAsync();

            return raw.Select(i => new AdminItemViewModel
            {
                ItemId = i.Id,
                ItemName = i.ItemName,
                Brand = i.Brand,
                CategoryName = i.CategoryName,
                SellerName = i.SellerName,
                SellerEmail = i.SellerEmail,
                Price = i.Price,
                Quantity = i.Quantity,
                ConditionText = ConditionText(i.Condition),
                Status = i.Status.ToString(),
                StatusText = ItemStatusText(i.Status),
                RejectionReason = i.RejectionReason,
                Province = i.Province,
                ImageUrl = i.ImageUrl,
                CreatedAt = i.CreatedAt
            }).ToList();
        }

        public async Task ApproveItemAsync(int itemId)
        {
            var item = await _unitOfWork.Items.GetByIdAsync(itemId)
                ?? throw new ArgumentException("Không tìm thấy sản phẩm.");

            item.Status = item.Quantity > 0 ? ItemStatus.Available : ItemStatus.Sold;
            item.RejectionReason = null;
            _unitOfWork.Items.Update(item);

            await _notificationService.AddAsync(
                item.SellerId,
                "Tin đăng đã được duyệt",
                $"Sản phẩm '{item.ItemName}' đã được quản trị viên duyệt và hiển thị mở bán.",
                "Item",
                item.Id);

            await _unitOfWork.SaveChangesAsync();
        }

        public async Task RejectItemAsync(int itemId, string reason)
        {
            var item = await _unitOfWork.Items.GetByIdAsync(itemId)
                ?? throw new ArgumentException("Không tìm thấy sản phẩm.");

            item.Status = ItemStatus.Rejected;
            item.RejectionReason = string.IsNullOrWhiteSpace(reason) ? "Nội dung chưa phù hợp quy định." : reason.Trim();
            _unitOfWork.Items.Update(item);

            await _notificationService.AddAsync(
                item.SellerId,
                "Tin đăng bị từ chối",
                $"Sản phẩm '{item.ItemName}' bị từ chối: {item.RejectionReason}",
                "Item",
                item.Id);

            await _unitOfWork.SaveChangesAsync();
        }

        public async Task ToggleItemHideAsync(int itemId)
        {
            var item = await _unitOfWork.Items.GetByIdAsync(itemId)
                ?? throw new ArgumentException("Không tìm thấy sản phẩm.");

            item.Status = item.Status == ItemStatus.Hidden
                ? (item.Quantity > 0 ? ItemStatus.Available : ItemStatus.Sold)
                : ItemStatus.Hidden;

            _unitOfWork.Items.Update(item);
            await _unitOfWork.SaveChangesAsync();
        }

        public async Task<List<AdminCategoryViewModel>> GetCategoriesAsync()
        {
            return await _unitOfWork.Categories
                .BuildQuery(_ => true)
                .OrderBy(c => c.ParentCategoryId != null)
                .ThenBy(c => c.CategoryName)
                .Select(c => new AdminCategoryViewModel
                {
                    CategoryId = c.Id,
                    CategoryName = c.CategoryName,
                    Description = c.Description,
                    ParentCategoryId = c.ParentCategoryId,
                    ParentCategoryName = c.ParentCategory != null ? c.ParentCategory.CategoryName : null,
                    IsActive = c.IsActive,
                    ItemCount = c.Items.Count
                })
                .ToListAsync();
        }

        public async Task<AdminCategoryFormViewModel?> GetCategoryForEditAsync(int id)
        {
            var cat = await _unitOfWork.Categories.GetByIdAsync(id);
            if (cat == null) return null;
            return new AdminCategoryFormViewModel
            {
                CategoryId = cat.Id,
                CategoryName = cat.CategoryName,
                Description = cat.Description,
                ParentCategoryId = cat.ParentCategoryId,
                IsActive = cat.IsActive
            };
        }

        public async Task SaveCategoryAsync(AdminCategoryFormViewModel model)
        {
            if (string.IsNullOrWhiteSpace(model.CategoryName))
                throw new ArgumentException("Vui lòng nhập tên danh mục.");

            if (model.CategoryId.HasValue)
            {
                var cat = await _unitOfWork.Categories.GetByIdAsync(model.CategoryId.Value)
                    ?? throw new ArgumentException("Không tìm thấy danh mục.");

                if (model.ParentCategoryId == cat.Id)
                    throw new ArgumentException("Danh mục không thể là cha của chính nó.");

                cat.CategoryName = model.CategoryName.Trim();
                cat.Description = string.IsNullOrWhiteSpace(model.Description) ? null : model.Description.Trim();
                cat.ParentCategoryId = model.ParentCategoryId;
                cat.IsActive = model.IsActive;
                _unitOfWork.Categories.Update(cat);
            }
            else
            {
                await _unitOfWork.Categories.AddAsync(new Category
                {
                    CategoryName = model.CategoryName.Trim(),
                    Description = string.IsNullOrWhiteSpace(model.Description) ? null : model.Description.Trim(),
                    ParentCategoryId = model.ParentCategoryId,
                    IsActive = model.IsActive
                });
            }

            await _unitOfWork.SaveChangesAsync();
        }

        public async Task ToggleCategoryActiveAsync(int id)
        {
            var cat = await _unitOfWork.Categories.GetByIdAsync(id)
                ?? throw new ArgumentException("Không tìm thấy danh mục.");

            cat.IsActive = !cat.IsActive;
            _unitOfWork.Categories.Update(cat);
            await _unitOfWork.SaveChangesAsync();
        }

        public async Task<List<AdminOrderViewModel>> SearchOrdersAsync(string? status = null, string? search = null)
        {
            var query = _unitOfWork.Orders.BuildQuery(_ => true);

            if (!string.IsNullOrWhiteSpace(status) && Enum.TryParse<OrderStatus>(status, true, out var st))
                query = query.Where(o => o.Status == st);

            if (!string.IsNullOrWhiteSpace(search))
            {
                var kw = search.Trim();
                query = query.Where(o =>
                    o.Item.ItemName.Contains(kw) ||
                    o.Buyer.FullName.Contains(kw) ||
                    o.Seller.FullName.Contains(kw));
            }

            var raw = await query
                .OrderByDescending(o => o.CreatedAt)
                .Select(o => new
                {
                    o.Id,
                    ItemName = o.Item.ItemName,
                    BuyerName = o.Buyer.FullName,
                    o.BuyerPhone,
                    SellerName = o.Seller.FullName,
                    o.Quantity,
                    o.UnitPrice,
                    o.TotalPrice,
                    o.PaymentMethod,
                    o.IsPaid,
                    o.ShippingAddress,
                    o.Note,
                    o.CancelReason,
                    o.Status,
                    o.CreatedAt,
                    o.CompletedAt
                })
                .ToListAsync();

            return raw.Select(o => new AdminOrderViewModel
            {
                OrderId = o.Id,
                ItemName = o.ItemName,
                BuyerName = o.BuyerName,
                BuyerPhone = o.BuyerPhone,
                SellerName = o.SellerName,
                Quantity = o.Quantity,
                UnitPrice = o.UnitPrice,
                TotalPrice = o.TotalPrice,
                PaymentMethodText = o.PaymentMethod == PaymentMethod.Wallet ? "Ví SellMate" : "COD",
                IsPaid = o.IsPaid,
                ShippingAddress = o.ShippingAddress,
                Note = o.Note,
                CancelReason = o.CancelReason,
                Status = o.Status.ToString(),
                StatusText = OrderStatusText(o.Status),
                CreatedAt = o.CreatedAt,
                CompletedAt = o.CompletedAt
            }).ToList();
        }

        public async Task<List<AdminUserViewModel>> SearchUsersAsync(string? search = null)
        {
            var query = _userManager.Users.AsNoTracking();
            if (!string.IsNullOrWhiteSpace(search))
            {
                var kw = search.Trim();
                query = query.Where(u =>
                    u.FullName.Contains(kw) ||
                    (u.Email != null && u.Email.Contains(kw)) ||
                    (u.PhoneNumber != null && u.PhoneNumber.Contains(kw)));
            }

            var users = await query.OrderByDescending(u => u.CreatedAt).ToListAsync();
            var walletBalances = await _unitOfWork.WalletTransactions
                .BuildQuery(_ => true)
                .GroupBy(w => w.UserId)
                .Select(g => new { UserId = g.Key, Balance = g.Sum(x => x.Amount) })
                .ToDictionaryAsync(x => x.UserId, x => x.Balance);

            var itemCounts = await _unitOfWork.Items
                .BuildQuery(_ => true)
                .GroupBy(i => i.SellerId)
                .Select(g => new { UserId = g.Key, Count = g.Count() })
                .ToDictionaryAsync(x => x.UserId, x => x.Count);

            var buyCounts = await _unitOfWork.Orders
                .BuildQuery(_ => true)
                .GroupBy(o => o.BuyerId)
                .Select(g => new { UserId = g.Key, Count = g.Count() })
                .ToDictionaryAsync(x => x.UserId, x => x.Count);

            var sellCounts = await _unitOfWork.Orders
                .BuildQuery(_ => true)
                .GroupBy(o => o.SellerId)
                .Select(g => new { UserId = g.Key, Count = g.Count() })
                .ToDictionaryAsync(x => x.UserId, x => x.Count);

            var result = new List<AdminUserViewModel>();
            foreach (var u in users)
            {
                var roles = await _userManager.GetRolesAsync(u);
                result.Add(new AdminUserViewModel
                {
                    UserId = u.Id,
                    FullName = u.FullName,
                    Email = u.Email ?? string.Empty,
                    PhoneNumber = u.PhoneNumber,
                    RoleName = roles.FirstOrDefault() ?? "User",
                    IsActive = u.IsActive,
                    WalletBalance = walletBalances.GetValueOrDefault(u.Id, 0m),
                    ItemCount = itemCounts.GetValueOrDefault(u.Id, 0),
                    BuyOrderCount = buyCounts.GetValueOrDefault(u.Id, 0),
                    SellOrderCount = sellCounts.GetValueOrDefault(u.Id, 0),
                    CreatedAt = u.CreatedAt
                });
            }

            return result;
        }

        public async Task ToggleUserActiveAsync(string userId)
        {
            var user = await _userManager.FindByIdAsync(userId)
                ?? throw new ArgumentException("Không tìm thấy người dùng.");

            if (await _userManager.IsInRoleAsync(user, "Admin"))
                throw new InvalidOperationException("Không thể khóa tài khoản Quản trị viên.");

            user.IsActive = !user.IsActive;
            await _userManager.UpdateAsync(user);
        }

        public async Task<List<AdminReviewViewModel>> GetReviewsAsync()
        {
            return await _unitOfWork.Reviews
                .BuildQuery(_ => true)
                .OrderByDescending(r => r.CreatedAt)
                .Select(r => new AdminReviewViewModel
                {
                    ReviewId = r.Id,
                    OrderId = r.OrderId,
                    ItemName = r.Item.ItemName,
                    ReviewerName = r.Reviewer.FullName,
                    SellerName = r.Seller.FullName,
                    Rating = r.Rating,
                    Comment = r.Comment,
                    CreatedAt = r.CreatedAt
                })
                .ToListAsync();
        }

        public async Task DeleteReviewAsync(int reviewId)
        {
            var rev = await _unitOfWork.Reviews.GetByIdAsync(reviewId)
                ?? throw new ArgumentException("Không tìm thấy đánh giá.");

            _unitOfWork.Reviews.Delete(rev);
            await _unitOfWork.SaveChangesAsync();
        }
    }
}
