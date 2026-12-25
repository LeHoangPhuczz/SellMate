using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Project.Core.Models;

namespace Project.Data.Configurations.Catalog
{
    public class ItemConfiguration : IEntityTypeConfiguration<Item>
    {
        public void Configure(EntityTypeBuilder<Item> builder)
        {
            builder.Property(i => i.Id).HasColumnName("ItemId");
            builder.Property(i => i.ItemName).HasMaxLength(200).IsRequired();
            builder.Property(i => i.Brand).HasMaxLength(60);
            builder.Property(i => i.KnownDefects).HasMaxLength(1000);

            builder.Property(i => i.Price).HasPrecision(18, 2);
            builder.Property(i => i.OriginalPrice).HasPrecision(18, 2);
            builder.Property(i => i.Quantity).HasDefaultValue(1);

            builder.Property(i => i.RejectionReason).HasMaxLength(500);

            builder.Property(i => i.Province).HasMaxLength(50);
            builder.Property(i => i.Area).HasMaxLength(100);

            builder.HasIndex(i => i.Province);

            builder.HasOne(i => i.Seller)
                .WithMany(u => u.Items)
                .HasForeignKey(i => i.SellerId)
                .OnDelete(DeleteBehavior.Restrict);

            builder.HasOne(i => i.Category)
                .WithMany(c => c.Items)
                .HasForeignKey(i => i.CategoryId)
                .OnDelete(DeleteBehavior.Restrict);
        }
    }
}
