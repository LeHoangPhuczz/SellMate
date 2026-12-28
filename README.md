# SellMate (CMP177) — Ứng dụng mua bán đồ dùng cá nhân

Đồ án môn học **Lập trình trên thiết bị di động (CMP177)** — Trường Đại học Công nghệ TP. Hồ Chí Minh (HUTECH), Lớp `23DTHQA3`.

## 1. Cấu trúc hệ thống (4 tầng + Flutter + Web Admin)

| Thành phần | Mô tả | Cổng mặc định |
|---|---|---|
| `Project.Core` | Entity (11 bảng SQL Server), Enum, Interface, ViewModel Admin | — |
| `Project.Data` | `ApplicationDbContext`, Fluent API, Repository, UnitOfWork, Migrations, `DbSeeder` | — |
| `Project.Service` | Toàn bộ nghiệp vụ (Auth, Item, Order, Wallet, Favorite, Review, Notification, Chat, Admin) & DTO | — |
| `Project.Api` | ASP.NET Core 8 Web API (JWT Bearer) cho ứng dụng di động | `http://localhost:5091` |
| `Project.AdminSite` | Cổng quản trị Web Admin ASP.NET Core 8 MVC (Cookie Auth, Bootstrap 5, Chart.js) | `http://localhost:5092` |
| `mobile_app` | Ứng dụng di động Flutter 3 (Material 3, 5-tab MainShell, 16 màn hình) | Android Emulator |

## 2. Hướng dẫn cài đặt và chạy sau khi clone / pull

1. **Cấu hình SQL Server:**
   - Copy `Project.Api/appsettings.example.json` thành `Project.Api/appsettings.json`.
   - Copy `Project.AdminSite/appsettings.example.json` thành `Project.AdminSite/appsettings.json`.
   - Đổi `Server=.` thành `Server=.\SQLEXPRESS` hoặc `(localdb)\MSSQLLocalDB` tùy máy.
2. **Khởi tạo 11 bảng cơ sở dữ liệu bằng EF Core:**
   ```bash
   dotnet ef database update --project Project.Data --startup-project Project.Api
   ```
3. **Chạy Backend API (Terminal 1):**
   ```bash
   dotnet run --project Project.Api
   ```
4. **Chạy Web Admin Portal (Terminal 2):**
   ```bash
   dotnet run --project Project.AdminSite
   ```
   Truy cập trình duyệt tại `http://localhost:5092`.
5. **Chạy Flutter App trên máy ảo Android (Terminal 3):**
   ```bash
   cd mobile_app
   flutter pub get
   flutter run
   ```

## 3. Tài khoản mẫu tự động tạo (`DbSeeder`)

| Vai trò | Email | Mật khẩu | Dùng tại |
|---|---|---|---|
| Quản trị viên (`Admin`) | `admin@sellmate.vn` | `Admin@123` | Web Admin (`http://localhost:5092`) |
| Thành viên 1 (`User`) | `user1@sellmate.vn` | `User@123` | App Flutter (có sẵn sản phẩm & ví 5.000.000 đ) |
| Thành viên 2 (`User`) | `user2@sellmate.vn` | `User@123` | App Flutter (kiểm thử mua, chat, đánh giá) |
