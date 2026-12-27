# SellMate Mobile (CMP177) — Ứng dụng mua bán đồ dùng cá nhân

## 1. Hướng dẫn chạy project sau khi clone / pull
1. Copy `Project.Api/appsettings.example.json` thành `Project.Api/appsettings.json` (đổi `Server=.` thành `Server=.\SQLEXPRESS` nếu máy dùng SQL Express).
2. Cập nhật database bằng EF Core:
   ```bash
   dotnet ef database update --project Project.Data --startup-project Project.Api
   ```
3. Chạy Backend API ở cổng `http://localhost:5091` (Terminal 1):
   ```bash
   dotnet run --project Project.Api
   ```
4. Chạy Flutter App trên máy ảo Android (Terminal 2):
   ```bash
   cd mobile_app
   flutter pub get
   flutter run
   ```

## 2. Tài khoản mẫu tự động tạo (DbSeeder)
- Người dùng 1 (vừa mua vừa bán): `user1@sellmate.vn` / `User@123`
- Người dùng 2 (vừa mua vừa bán): `user2@sellmate.vn` / `User@123`
