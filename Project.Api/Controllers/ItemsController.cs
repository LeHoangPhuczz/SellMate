using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Project.Service.DTOs.Items;
using Project.Service.Interfaces;

namespace Project.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class ItemsController : ControllerBase
    {
        private const int MaxImagesPerUpload = 10;
        private const long MaxFileSizeBytes = 10 * 1024 * 1024; // 10MB
        private static readonly HashSet<string> AllowedExtensions = new(StringComparer.OrdinalIgnoreCase)
        {
            ".jpg", ".jpeg", ".png", ".webp", ".gif", ".heic"
        };

        private readonly IItemService _itemService;
        private readonly IWebHostEnvironment _env;

        public ItemsController(IItemService itemService, IWebHostEnvironment env)
        {
            _itemService = itemService;
            _env = env;
        }

        // GET: api/items?categoryId=&search=&province=&sellerId=
        [HttpGet]
        public async Task<IActionResult> GetAll(
            [FromQuery] int? categoryId = null,
            [FromQuery] string? search = null,
            [FromQuery] string? province = null,
            [FromQuery] string? sellerId = null)
        {
            return Ok(await _itemService.GetAllAsync(categoryId, search, province, sellerId));
        }

        // GET: api/items/my
        [Authorize]
        [HttpGet("my")]
        public async Task<IActionResult> GetMyItems()
        {
            var sellerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(sellerId))
                return Unauthorized();

            return Ok(await _itemService.GetMyItemsAsync(sellerId));
        }

        // GET: api/items/5
        [HttpGet("{id:int}")]
        public async Task<IActionResult> GetById(int id)
        {
            var item = await _itemService.GetByIdAsync(id);
            if (item == null)
                return NotFound();

            return Ok(item);
        }

        // POST: api/items
        [Authorize]
        [HttpPost]
        public async Task<IActionResult> Create([FromBody] CreateItemDto dto)
        {
            var sellerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(sellerId))
                return Unauthorized();

            try
            {
                var created = await _itemService.CreateAsync(sellerId, dto);
                return CreatedAtAction(nameof(GetById), new { id = created.ItemId }, created);
            }
            catch (ArgumentException ex)
            {
                return BadRequest(ex.Message);
            }
        }

        // PUT: api/items/5
        [Authorize]
        [HttpPut("{id:int}")]
        public async Task<IActionResult> Update(int id, [FromBody] CreateItemDto dto)
        {
            var sellerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(sellerId))
                return Unauthorized();

            try
            {
                var updated = await _itemService.UpdateAsync(sellerId, id, dto);
                return Ok(updated);
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (ArgumentException ex)
            {
                return BadRequest(ex.Message);
            }
        }

        // PATCH: api/items/5/toggle-visibility
        [Authorize]
        [HttpPatch("{id:int}/toggle-visibility")]
        public async Task<IActionResult> ToggleVisibility(int id)
        {
            var sellerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(sellerId))
                return Unauthorized();

            try
            {
                var updated = await _itemService.ToggleVisibilityAsync(sellerId, id);
                return Ok(updated);
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (ArgumentException ex)
            {
                return BadRequest(ex.Message);
            }
        }

        // DELETE: api/items/5
        [Authorize]
        [HttpDelete("{id:int}")]
        public async Task<IActionResult> Delete(int id)
        {
            var sellerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(sellerId))
                return Unauthorized();

            try
            {
                bool ok = await _itemService.DeleteAsync(sellerId, id);
                if (!ok)
                    return NotFound();
                return Ok(new { message = "Đã xóa tin đăng." });
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
        }

        // POST: api/items/upload-images
        [Authorize]
        [HttpPost("upload-images")]
        [RequestSizeLimit(100 * 1024 * 1024)]
        public async Task<IActionResult> UploadImages([FromForm] List<IFormFile> files)
        {
            if (files == null || files.Count == 0)
                return BadRequest("Vui lòng chọn ít nhất 1 ảnh.");

            if (files.Count > MaxImagesPerUpload)
                return BadRequest($"Chỉ được tải lên tối đa {MaxImagesPerUpload} ảnh.");

            var webRoot = _env.WebRootPath;
            if (string.IsNullOrWhiteSpace(webRoot))
                webRoot = Path.Combine(_env.ContentRootPath, "wwwroot");

            var uploadDir = Path.Combine(webRoot, "uploads", "items");
            Directory.CreateDirectory(uploadDir);

            var imageUrls = new List<string>();
            foreach (var file in files)
            {
                if (file.Length <= 0)
                    continue;

                if (file.Length > MaxFileSizeBytes)
                    return BadRequest($"Ảnh '{file.FileName}' vượt quá dung lượng tối đa 10MB.");

                var ext = Path.GetExtension(file.FileName);
                if (string.IsNullOrWhiteSpace(ext) || !AllowedExtensions.Contains(ext))
                    return BadRequest($"Định dạng ảnh '{file.FileName}' không được hỗ trợ.");

                var fileName = $"{Guid.NewGuid():N}{ext.ToLowerInvariant()}";
                var fullPath = Path.Combine(uploadDir, fileName);

                await using var stream = new FileStream(fullPath, FileMode.Create);
                await file.CopyToAsync(stream);

                imageUrls.Add($"/uploads/items/{fileName}");
            }

            if (imageUrls.Count == 0)
                return BadRequest("Không có ảnh hợp lệ để tải lên.");

            return Ok(new { imageUrls });
        }
    }
}
