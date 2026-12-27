using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Project.Core.Models;

namespace Project.Data.Configurations.Orders
{
    public class OrderConfiguration : IEntityTypeConfiguration<Order>
    {
        public void Configure(EntityTypeBuilder<Order> builder)
        {
            builder.Property(o => o.Id).HasColumnName("OrderId");
            builder.Property(o => o.UnitPrice).HasPrecision(18, 2);
            builder.Property(o => o.TotalPrice).HasPrecision(18, 2);
            builder.Property(o => o.ShippingAddress).HasMaxLength(300);
            builder.Property(o => o.BuyerPhone).HasMaxLength(20);
            builder.Property(o => o.Note).HasMaxLength(500);
            builder.Property(o => o.CancelReason).HasMaxLength(300);

            builder.HasIndex(o => new { o.BuyerId, o.CreatedAt });
            builder.HasIndex(o => new { o.SellerId, o.Status, o.CreatedAt });

            builder.HasOne(o => o.Item)
                .WithMany()
                .HasForeignKey(o => o.ItemId)
                .OnDelete(DeleteBehavior.Restrict);

            builder.HasOne(o => o.Buyer)
                .WithMany()
                .HasForeignKey(o => o.BuyerId)
                .OnDelete(DeleteBehavior.Restrict);

            builder.HasOne(o => o.Seller)
                .WithMany()
                .HasForeignKey(o => o.SellerId)
                .OnDelete(DeleteBehavior.Restrict);
        }
    }
}
