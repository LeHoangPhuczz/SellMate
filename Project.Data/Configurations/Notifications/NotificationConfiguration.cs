using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Project.Core.Models;

namespace Project.Data.Configurations.Notifications
{
    public class NotificationConfiguration : IEntityTypeConfiguration<Notification>
    {
        public void Configure(EntityTypeBuilder<Notification> builder)
        {
            builder.Property(n => n.Id).HasColumnName("NotificationId");
            builder.Property(n => n.Title).HasMaxLength(150).IsRequired();
            builder.Property(n => n.Message).HasMaxLength(500).IsRequired();
            builder.Property(n => n.Type).HasMaxLength(30).IsRequired();

            builder.HasIndex(n => new { n.UserId, n.IsRead, n.CreatedAt });

            builder.HasOne(n => n.User)
                .WithMany()
                .HasForeignKey(n => n.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        }
    }
}
