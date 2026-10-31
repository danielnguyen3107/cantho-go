# CầnThơ Go

Ứng dụng hướng dẫn du lịch Cần Thơ tích hợp trợ lý AI — đồ án môn học.

Demo tập trung vào 3 địa điểm chính (Bến Ninh Kiều, Chợ nổi Cái Răng, Đình Bình Thủy)
và mạng lưới quán ăn, điểm check-in quanh mỗi điểm.

## Tính năng hiện có

- **Khám phá:** danh sách địa điểm chính → chi tiết (địa chỉ, giờ mở cửa, giá vé, mẹo,
  "Ăn gì gần đây", "Check-in gần đây").
- **Bản đồ:** marker địa điểm; bấm vào → zoom vào cụm, hiện quán ăn và điểm check-in;
  popup; **chỉ đường vẽ ngay trong app**; vị trí của tôi; chế độ giả lập vị trí khi demo.
- **Dữ liệu:** Supabase (PostgreSQL + PostGIS); tự chuyển sang dữ liệu Mock khi chưa cấu hình.

## Công nghệ

Flutter · Riverpod · go_router · flutter_map + OpenStreetMap · OSRM · Supabase (PostgreSQL, PostGIS)

## Cài đặt

### 1. Yêu cầu

- Flutter SDK (stable), kiểm tra bằng `flutter doctor`
- Android Studio (để có Android SDK) nếu chạy trên điện thoại

### 2. Database (Supabase)

1. Tạo project tại [supabase.com](https://supabase.com).
2. Vào **SQL Editor**, chạy lần lượt:
   - `supabase/01_schema.sql` — tạo bảng, view, hàm, phân quyền
   - `supabase/02_seed.sql` — dữ liệu ban đầu
3. Copy `env.example.json` thành `env.json`, điền **Project URL** và **anon / publishable key**
   (Project Settings → API Keys). **Không** dùng service_role / secret key.

> `env.json` đã nằm trong `.gitignore` — không commit file này.

### 3. Chạy app

```bash
flutter pub get
flutter run -d chrome --dart-define-from-file=env.json   # Chrome
flutter run --dart-define-from-file=env.json             # điện thoại Android
```

Không truyền `env.json` → app chạy bằng dữ liệu Mock.

## Cấu trúc thư mục

```
lib/
├── main.dart, app.dart
├── core/                 # env, theme, router
└── features/
    ├── places/
    │   ├── domain/       # model Place
    │   ├── data/         # PlaceRepository: Mock + Supabase
    │   └── presentation/ # providers, màn hình danh sách, chi tiết
    └── map/
        ├── data/         # RouteRepository (OSRM)
        └── presentation/ # màn hình bản đồ
supabase/                 # script SQL tạo CSDL
```

Kiến trúc 3 tầng (Presentation → Domain → Data) + Repository pattern:
đổi nguồn dữ liệu chỉ cần sửa `placeRepositoryProvider`.

## Quy ước Git

- Nhánh: `feature/...`, `fix/...`, `docs/...`, `refactor/...`
- Commit: [Conventional Commits](https://www.conventionalcommits.org) — `feat(map): vẽ đường đi trong app`

## Ghi chú

- Server OSRM công khai và tile OpenStreetMap chỉ dùng cho demo.
- Dữ liệu quán ăn thu thập từ các bài viết du lịch (10/2026), phục vụ mục đích học tập.
