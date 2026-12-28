using System.ComponentModel.DataAnnotations;

namespace Project.Service.DTOs.Chat
{
    public class ChatMessageDto
    {
        public int MessageId { get; set; }
        public int OrderId { get; set; }
        public string SenderId { get; set; } = string.Empty;
        public string SenderName { get; set; } = string.Empty;
        public string Content { get; set; } = string.Empty;
        public DateTime CreatedAt { get; set; }
    }

    public class SendChatMessageDto
    {
        [Required(ErrorMessage = "Vui lòng nhập nội dung tin nhắn.")]
        [MaxLength(1000)]
        public string Content { get; set; } = string.Empty;
    }
}
