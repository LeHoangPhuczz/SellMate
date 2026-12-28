using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Project.Core.ViewModels;
using Project.Service.Interfaces;

namespace Project.AdminSite.Controllers
{
    [Authorize(Roles = "Admin")]
    public class CategoriesController : Controller
    {
        private readonly IAdminService _adminService;

        public CategoriesController(IAdminService adminService)
        {
            _adminService = adminService;
        }

        public async Task<IActionResult> Index()
        {
            var list = await _adminService.GetCategoriesAsync();
            return View(list);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Save(AdminCategoryFormViewModel model)
        {
            try
            {
                await _adminService.SaveCategoryAsync(model);
                TempData["Success"] = model.CategoryId.HasValue
                    ? "Đã cập nhật danh mục."
                    : "Đã thêm danh mục mới.";
            }
            catch (Exception ex)
            {
                TempData["Error"] = ex.Message;
            }
            return RedirectToAction(nameof(Index));
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> ToggleActive(int id)
        {
            try
            {
                await _adminService.ToggleCategoryActiveAsync(id);
                TempData["Success"] = "Đã cập nhật trạng thái danh mục.";
            }
            catch (Exception ex)
            {
                TempData["Error"] = ex.Message;
            }
            return RedirectToAction(nameof(Index));
        }
    }
}
