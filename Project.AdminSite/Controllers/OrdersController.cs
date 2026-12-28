using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Project.Service.Interfaces;

namespace Project.AdminSite.Controllers
{
    [Authorize(Roles = "Admin")]
    public class OrdersController : Controller
    {
        private readonly IAdminService _adminService;

        public OrdersController(IAdminService adminService)
        {
            _adminService = adminService;
        }

        public async Task<IActionResult> Index(string? status = null, string? search = null)
        {
            ViewBag.Status = status;
            ViewBag.Search = search;
            var list = await _adminService.SearchOrdersAsync(status, search);
            return View(list);
        }
    }
}
