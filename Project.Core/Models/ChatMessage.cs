namespace Project.Core.Models
{
    public class ChatMessage : BaseEntity
    {
        public int OrderId { get; set; }

        public string SenderId { get; set; } = string.Empty;

        public string Content { get; set; } = string.Empty;

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public Order Order { get; set; } = null!;

        public ApplicationUser Sender { get; set; } = null!;
    }
}
