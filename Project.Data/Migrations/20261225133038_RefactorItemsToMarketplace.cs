using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Project.Data.Migrations
{
    /// <inheritdoc />
    public partial class RefactorItemsToMarketplace : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Items_AspNetUsers_OwnerId",
                table: "Items");

            migrationBuilder.DropColumn(
                name: "DepositAmount",
                table: "Items");

            migrationBuilder.DropColumn(
                name: "DiscountMinDays",
                table: "Items");

            migrationBuilder.RenameColumn(
                name: "RequireVerifiedRenter",
                table: "Items",
                newName: "IsNegotiable");

            migrationBuilder.RenameColumn(
                name: "PricePerDay",
                table: "Items",
                newName: "Price");

            migrationBuilder.RenameColumn(
                name: "OwnerId",
                table: "Items",
                newName: "SellerId");

            migrationBuilder.RenameIndex(
                name: "IX_Items_OwnerId",
                table: "Items",
                newName: "IX_Items_SellerId");

            migrationBuilder.AddColumn<decimal>(
                name: "OriginalPrice",
                table: "Items",
                type: "decimal(18,2)",
                precision: 18,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "Quantity",
                table: "Items",
                type: "int",
                nullable: false,
                defaultValue: 1);

            migrationBuilder.AddForeignKey(
                name: "FK_Items_AspNetUsers_SellerId",
                table: "Items",
                column: "SellerId",
                principalTable: "AspNetUsers",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Items_AspNetUsers_SellerId",
                table: "Items");

            migrationBuilder.DropColumn(
                name: "OriginalPrice",
                table: "Items");

            migrationBuilder.DropColumn(
                name: "Quantity",
                table: "Items");

            migrationBuilder.RenameColumn(
                name: "SellerId",
                table: "Items",
                newName: "OwnerId");

            migrationBuilder.RenameColumn(
                name: "Price",
                table: "Items",
                newName: "PricePerDay");

            migrationBuilder.RenameColumn(
                name: "IsNegotiable",
                table: "Items",
                newName: "RequireVerifiedRenter");

            migrationBuilder.RenameIndex(
                name: "IX_Items_SellerId",
                table: "Items",
                newName: "IX_Items_OwnerId");

            migrationBuilder.AddColumn<decimal>(
                name: "DepositAmount",
                table: "Items",
                type: "decimal(18,2)",
                precision: 18,
                scale: 2,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.AddColumn<int>(
                name: "DiscountMinDays",
                table: "Items",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddForeignKey(
                name: "FK_Items_AspNetUsers_OwnerId",
                table: "Items",
                column: "OwnerId",
                principalTable: "AspNetUsers",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);
        }
    }
}
