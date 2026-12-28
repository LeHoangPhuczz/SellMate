using Project.Service.DTOs.Auth;

namespace Project.Service.Interfaces
{
    public interface IAuthService
    {
        Task RegisterAsync(RegisterDto dto);
        Task<LoginResult> LoginAsync(string email, string password);
        Task<UserProfileDto?> GetProfileAsync(string userId);
        Task<UserProfileDto> UpdateProfileAsync(string userId, UpdateProfileDto dto);
        Task ChangePasswordAsync(string userId, ChangePasswordDto dto);
    }
}
