using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Project.Service.DTOs.Reviews;
using Project.Service.Interfaces;

namespace Project.Api.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class ReviewsController : ControllerBase
    {
        private readonly IReviewService _reviewService;

        public ReviewsController(IReviewService reviewService)
        {
            _reviewService = reviewService;
        }

        // GET: api/reviews/seller/{sellerId}
        [AllowAnonymous]
        [HttpGet("seller/{sellerId}")]
        public async Task<IActionResult> GetSellerProfile(string sellerId)
        {
            var profile = await _reviewService.GetSellerProfileAsync(sellerId);
            if (profile == null)
                return NotFound();

            return Ok(profile);
        }

        // POST: api/reviews
        [Authorize]
        [HttpPost]
        public async Task<IActionResult> Create([FromBody] CreateReviewDto dto)
        {
            var reviewerId = User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (string.IsNullOrEmpty(reviewerId))
                return Unauthorized();

            try
            {
                var created = await _reviewService.CreateReviewAsync(reviewerId, dto);
                return Ok(created);
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
            {
                return BadRequest(ex.Message);
            }
        }
    }
}
