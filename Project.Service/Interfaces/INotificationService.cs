using Project.Service.DTOs.Notifications;

namespace Project.Service.Interfaces
{
    public interface INotificationService
    {
        Task AddAsync(string userId, string title, string message, string type = "System", int? relatedId = null);
        Task<List<NotificationDto>> GetMyNotificationsAsync(string userId);
        Task<int> GetUnreadCountAsync(string userId);
        Task MarkAllReadAsync(string userId);
    }
}
