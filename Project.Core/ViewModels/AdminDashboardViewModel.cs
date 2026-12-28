namespace Project.Core.ViewModels
{
    public class MonthlySalesPoint
    {
        public string MonthLabel { get; set; } = string.Empty;
        public decimal Revenue { get; set; }
        public int OrderCount { get; set; }
    }

    public class AdminDashboardViewModel
    {
        public int TotalUsers { get; set; }
        public int ActiveItems { get; set; }
        public int PendingItems { get; set; }
        public int TotalOrders { get; set; }
        public int CompletedOrders { get; set; }
        public decimal TotalGmv { get; set; }
        public List<MonthlySalesPoint> MonthlySales { get; set; } = new();
        public List<AdminOrderViewModel> RecentOrders { get; set; } = new();
        public List<AdminItemViewModel> PendingApprovalItems { get; set; } = new();
    }
}
