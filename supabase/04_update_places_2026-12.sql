-- =====================================================================
-- CầnThơ Go — Cập nhật danh sách địa điểm (07/12/2026)
-- Dùng cho database ĐÃ chạy 02_seed.sql bản cũ. Chạy lại được nhiều lần.
--   - Bỏ: Nem nướng Thanh Vân, Bò tùng xẻo Nữ Nhi Hồng
--   - Thêm: Bún mắm Chợ Sắt (cụm Bến Ninh Kiều)
-- (Database mới tạo từ đầu: chỉ cần 02_seed.sql bản mới, không cần file này.)
-- =====================================================================

-- 1. Xóa 2 quán (place_dishes tự xóa theo nhờ ON DELETE CASCADE)
delete from public.places where slug in ('nem-nuong-thanh-van', 'bo-tung-xeo-nu-nhi-hong');
delete from public.dishes where slug in ('nem-nuong', 'bo-tung-xeo');

-- 2. Thêm Bún mắm Chợ Sắt
insert into public.dishes (slug, name, description) values
  ('bun-mam', '{"vi": "Bún mắm", "en": "Fermented fish noodle soup"}',
   '{"vi": "Bún nước lèo nấu từ mắm cá linh, cá sặc, ăn kèm heo quay, tôm, cà tím và nhiều rau."}')
on conflict (slug) do update set name = excluded.name, description = excluded.description;

insert into public.places
  (slug, type, parent_id, category_id, name, description, address, location,
   open_hours, tips, signature_dish, price_range, sort_order)
values (
  'bun-mam-cho-sat', 'food',
  (select id from public.places where slug = 'ben-ninh-kieu'),
  (select id from public.categories where code = 'an_uong'),
  '{"vi": "Bún mắm Chợ Sắt"}',
  '{"vi": "Quán bún mắm gia truyền hơn 40 năm, nằm trong hẻm, không có biển hiệu. Mỗi ngày chỉ nấu một nồi nước lèo, hết là nghỉ."}',
  'Hẻm đường Điện Biên Phủ, gần chợ sắt An Lạc, Ninh Kiều',
  'SRID=4326;POINT(105.7790 10.0395)',   -- TODO: tọa độ ước lượng
  'Từ 12:00, thường hết khoảng 14:00',
  'Đến sớm ngay khi mở bán; quán nhỏ, không có biển hiệu.',
  'Bún mắm', '38.000 đ/tô', 3)
on conflict (slug) do update set
  parent_id = excluded.parent_id, name = excluded.name, description = excluded.description,
  address = excluded.address, location = excluded.location, open_hours = excluded.open_hours,
  tips = excluded.tips, signature_dish = excluded.signature_dish,
  price_range = excluded.price_range, sort_order = excluded.sort_order;

insert into public.place_dishes (place_id, dish_id, is_signature)
select p.id, d.id, true
from public.places p, public.dishes d
where p.slug = 'bun-mam-cho-sat' and d.slug = 'bun-mam'
on conflict (place_id, dish_id) do nothing;

-- 3. Kiểm tra: phải ra 9 dòng (3 chính + 6 phụ)
select type, parent_slug, name from public.places_view order by parent_slug nulls first, sort_order;
