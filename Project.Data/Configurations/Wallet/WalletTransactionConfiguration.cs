using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Project.Core.Models;

namespace Project.Data.Configurations.Wallet
{
    public class WalletTransactionConfiguration : IEntityTypeConfiguration<WalletTransaction>
    {
        public void Configure(EntityTypeBuilder<WalletTransaction> builder)
        {
            builder.Property(w => w.Id).HasColumnName("WalletTransactionId");
            builder.Property(w => w.Amount).HasPrecision(18, 2);
            builder.Property(w => w.Note).HasMaxLength(300);

            builder.HasIndex(w => new { w.UserId, w.CreatedAt });

            builder.HasOne(w => w.User)
                .WithMany(u => u.WalletTransactions)
                .HasForeignKey(w => w.UserId)
                .OnDelete(DeleteBehavior.Restrict);

            builder.HasOne(w => w.Order)
                .WithMany()
                .HasForeignKey(w => w.OrderId)
                .OnDelete(DeleteBehavior.SetNull);
        }
    }
}
