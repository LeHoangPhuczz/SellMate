using Microsoft.EntityFrameworkCore;
using Project.Core.Interfaces.Persistence;
using Project.Core.Models;
using Project.Service.DTOs.Notifications;
using Project.Service.Interfaces;

namespace Project.Service.Services
{
    public class NotificationService : INotificationService
    {
        private readonly IUnitOfWork _unitOfWork;

        public NotificationService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        public async Task AddAsync(
            string userId,
            string title,
            string message,
            string type = "System",
            int? relatedId = null)
        {
            await _unitOfWork.Notifications.AddAsync(new Notification
            {
                UserId = userId,
                Title = title.Trim(),
                Message = message.Trim(),
                Type = type,
                RelatedId = relatedId,
                IsRead = false,
                CreatedAt = DateTime.UtcNow
            });
        }

        public async Task<List<NotificationDto>> GetMyNotificationsAsync(string userId)
        {
            return await _unitOfWork.Notifications
                .BuildQuery(n => n.UserId == userId)
                .OrderByDescending(n => n.CreatedAt)
                .Take(50)
                .Select(n => new NotificationDto
                {
                    NotificationId = n.Id,
                    Title = n.Title,
                    Message = n.Message,
                    Type = n.Type,
                    RelatedId = n.RelatedId,
                    IsRead = n.IsRead,
                    CreatedAt = n.CreatedAt
                })
                .ToListAsync();
        }

        public async Task<int> GetUnreadCountAsync(string userId)
        {
            return await _unitOfWork.Notifications
                .BuildQuery(n => n.UserId == userId && !n.IsRead)
                .CountAsync();
        }

        public async Task MarkAllReadAsync(string userId)
        {
            var unreadIds = await _unitOfWork.Notifications
                .BuildQuery(n => n.UserId == userId && !n.IsRead)
                .Select(n => n.Id)
                .ToListAsync();

            if (unreadIds.Count == 0)
                return;

            var items = await _unitOfWork.Notifications.GetByIdsAsync(unreadIds);
            foreach (var n in items)
            {
                n.IsRead = true;
                _unitOfWork.Notifications.Update(n);
            }
            await _unitOfWork.SaveChangesAsync();
        }
    }
}
