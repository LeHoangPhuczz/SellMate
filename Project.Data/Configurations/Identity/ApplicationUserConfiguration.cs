using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Project.Core.Models;

namespace Project.Data.Configurations.Identity
{
    public class ApplicationUserConfiguration : IEntityTypeConfiguration<ApplicationUser>
    {
        public void Configure(EntityTypeBuilder<ApplicationUser> builder)
        {
            builder.Property(u => u.FullName).HasMaxLength(150);
            builder.Property(u => u.PhoneNumber).HasMaxLength(20);
            builder.Property(u => u.AvatarUrl).HasMaxLength(500);
            builder.Property(u => u.Adress).HasMaxLength(300);
            builder.Property(u => u.Bio).HasMaxLength(500);

            // Mỗi SĐT chỉ thuộc 1 tài khoản (bỏ qua các dòng null)
            builder.HasIndex(u => u.PhoneNumber)
                .IsUnique()
                .HasFilter("[PhoneNumber] IS NOT NULL");
        }
    }
}
