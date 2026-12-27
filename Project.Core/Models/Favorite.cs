namespace Project.Core.Models
{
    public class Favorite : BaseEntity
    {
        public string UserId { get; set; } = string.Empty;

        public int ItemId { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public ApplicationUser User { get; set; } = null!;

        public Item Item { get; set; } = null!;
    }
}
