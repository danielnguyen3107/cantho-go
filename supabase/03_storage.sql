-- =====================================================================
-- CầnThơ Go — Ảnh địa điểm (Supabase Storage)
-- Chạy SAU 01_schema.sql và 02_seed.sql. Chạy lại được nhiều lần.
-- =====================================================================

-- 1. Bucket công khai: ai cũng XEM được ảnh qua URL; chỉ admin (Dashboard) tải lên.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('place-images', 'place-images', true, 1048576,          -- tối đa 1 MB/ảnh
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 2. Quy ước: mỗi điểm một thư mục theo slug, ảnh đánh số; ảnh 1 là ảnh bìa.
--    Cột places.images lưu ĐƯỜNG DẪN (không lưu URL đầy đủ) → đổi project/CDN
--    không phải sửa dữ liệu; app tự ghép URL.
--
--    Sau khi tải ảnh lên bucket, bỏ comment và sửa danh sách cho khớp:
--
-- update public.places set images = array['ben-ninh-kieu/1.jpg', 'ben-ninh-kieu/2.jpg']
--   where slug = 'ben-ninh-kieu';
-- update public.places set images = array['cho-noi-cai-rang/1.jpg']
--   where slug = 'cho-noi-cai-rang';
-- update public.places set images = array['dinh-binh-thuy/1.jpg']
--   where slug = 'dinh-binh-thuy';

-- 3. Kiểm tra: điểm nào chưa có ảnh
-- select slug, type, cardinality(images) as so_anh from public.places order by sort_order;
