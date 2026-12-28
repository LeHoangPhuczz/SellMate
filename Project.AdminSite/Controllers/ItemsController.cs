using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Project.Service.Interfaces;

namespace Project.AdminSite.Controllers
{
    [Authorize(Roles = "Admin")]
    public class ItemsController : Controller
    {
        private readonly IAdminService _adminService;
        private readonly IConfiguration _config;

        public ItemsController(IAdminService adminService, IConfiguration config)
        {
            _adminService = adminService;
            _config = config;
        }

        public async Task<IActionResult> Index(string? search = null, string? status = null)
        {
            ViewBag.Search = search;
            ViewBag.Status = status;
            ViewBag.ApiBaseUrl = _config["ApiBaseUrl"] ?? "http://localhost:5091";
            var list = await _adminService.SearchItemsAsync(search, status);
            return View(list);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Approve(int id)
        {
            try
            {
                await _adminService.ApproveItemAsync(id);
                TempData["Success"] = $"Đã duyệt tin đăng #{id}.";
            }
            catch (Exception ex)
            {
                TempData["Error"] = ex.Message;
            }
            return RedirectToAction(nameof(Index));
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Reject(int id, string reason)
        {
            try
            {
                await _adminService.RejectItemAsync(id, reason);
                TempData["Success"] = $"Đã từ chối tin đăng #{id}.";
            }
            catch (Exception ex)
            {
                TempData["Error"] = ex.Message;
            }
            return RedirectToAction(nameof(Index));
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> ToggleHide(int id)
        {
            try
            {
                await _adminService.ToggleItemHideAsync(id);
                TempData["Success"] = $"Đã cập nhật trạng thái hiển thị sản phẩm #{id}.";
            }
            catch (Exception ex)
            {
                TempData["Error"] = ex.Message;
            }
            return RedirectToAction(nameof(Index));
        }
    }
}
