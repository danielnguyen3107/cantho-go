-- =====================================================================
-- CầnThơ Go — Dữ liệu ban đầu (3 cụm, 7 điểm phụ, 4 món ăn)
-- Chạy SAU 01_schema.sql. Chạy lại được: dữ liệu cũ được cập nhật theo slug.
--
-- LƯU Ý: tọa độ đang là ƯỚC LƯỢNG. Sửa sau trong Table Editor, hoặc:
--   update places set location = 'SRID=4326;POINT(<lng> <lat>)'
--   where slug = 'dinh-binh-thuy';
-- (chú ý thứ tự: KINH ĐỘ trước, VĨ ĐỘ sau)
-- =====================================================================

-- ---------------------------------------------------------------------
-- Loại hình
-- ---------------------------------------------------------------------
insert into public.categories (code, name) values
  ('bieu_tuong', '{"vi": "Biểu tượng thành phố", "en": "City landmark"}'),
  ('song_nuoc',  '{"vi": "Sông nước",            "en": "River life"}'),
  ('lich_su',    '{"vi": "Lịch sử, văn hóa",     "en": "History & culture"}'),
  ('an_uong',    '{"vi": "Ăn uống",              "en": "Food & drink"}'),
  ('check_in',   '{"vi": "Check-in",             "en": "Photo spot"}')
on conflict (code) do update set name = excluded.name;

-- ---------------------------------------------------------------------
-- Địa điểm chính
-- ---------------------------------------------------------------------
insert into public.places
  (slug, type, category_id, name, description, address, location,
   open_hours, ticket_price, best_time, tips, sort_order)
values
  ('ben-ninh-kieu', 'main',
   (select id from public.categories where code = 'bieu_tuong'),
   '{"vi": "Bến Ninh Kiều", "en": "Ninh Kieu Wharf"}',
   '{"vi": "Biểu tượng của Cần Thơ bên sông Hậu, có tượng Bác Hồ, công viên ven sông và cầu đi bộ lên đèn về đêm. Đây cũng là nơi xuất phát các ghe đi chợ nổi Cái Răng."}',
   'Đường Hai Bà Trưng, phường Tân An, Ninh Kiều',
   'SRID=4326;POINT(105.7879 10.0340)',
   'Cả ngày', 'Miễn phí', '17:00–21:00',
   'Dạo cầu đi bộ lúc lên đèn, ghé chợ đêm ăn vặt; đặt ghe đi chợ nổi cho sáng hôm sau ngay tại bến.',
   1),

  ('cho-noi-cai-rang', 'main',
   (select id from public.categories where code = 'song_nuoc'),
   '{"vi": "Chợ nổi Cái Răng", "en": "Cai Rang Floating Market"}',
   '{"vi": "Chợ nổi trên sông, ghe xuồng buôn bán nông sản và trái cây. Mỗi ghe treo hàng trên \"cây bẹo\" để báo mình bán gì. Trên chợ có ghe bán hủ tiếu, bún riêu, cà phê, trái cây cắt sẵn."}',
   'Sông Cái Răng, quận Cái Răng (khu vực gần cầu Cái Răng)',
   'SRID=4326;POINT(105.7451 10.0034)',
   'Khoảng 5:00–9:00', 'Thăm chợ miễn phí; ghe khoảng 80.000–100.000 đ/người', '5:30–7:30',
   'Đi càng sớm chợ càng đông; chuyến đi 2–4 tiếng; thử ăn sáng ngay trên ghe.',
   2),

  ('dinh-binh-thuy', 'main',
   (select id from public.categories where code = 'lich_su'),
   '{"vi": "Đình Bình Thủy", "en": "Binh Thuy Communal House"}',
   '{"vi": "Ngôi đình xây lần đầu năm 1844, mang diện mạo hiện nay sau đợt trùng tu 1909–1910, kiến trúc gỗ chạm khắc tinh xảo, nằm ngay dưới chân cầu Bình Thủy. Nơi diễn ra lễ hội Kỳ yên Thượng điền (12–14/4 âm lịch)."}',
   '46/11A Lê Hồng Phong, phường Bình Thủy, Bình Thủy',
   'SRID=4326;POINT(105.7406 10.0806)',
   '7:30–10:30, 13:30–17:30', 'Chưa xác nhận', '8:00–10:00',
   'Ăn mặc lịch sự; kết hợp ghé Nhà cổ Bình Thủy gần đó (nghỉ trưa 12:00–14:00).',
   3)
on conflict (slug) do update set
  type = excluded.type, category_id = excluded.category_id, name = excluded.name,
  description = excluded.description, address = excluded.address, location = excluded.location,
  open_hours = excluded.open_hours, ticket_price = excluded.ticket_price,
  best_time = excluded.best_time, tips = excluded.tips, sort_order = excluded.sort_order;

-- ---------------------------------------------------------------------
-- Điểm phụ (parent_id lấy theo slug địa điểm chính)
-- ---------------------------------------------------------------------
insert into public.places
  (slug, type, parent_id, category_id, name, description, address, location,
   open_hours, ticket_price, best_time, signature_dish, price_range, sort_order)
select
  v.slug, v.type::public.place_type,
  (select id from public.places where slug = v.parent_slug),
  (select id from public.categories where code = v.category_code),
  jsonb_build_object('vi', v.name),
  jsonb_build_object('vi', v.description),
  v.address,
  ('SRID=4326;POINT(' || v.lng || ' ' || v.lat || ')')::extensions.geography,
  v.open_hours, v.ticket_price, v.best_time, v.signature_dish, v.price_range, v.sort_order
from (values
  -- Cụm Bến Ninh Kiều
  ('cau-di-bo-ninh-kieu', 'checkin', 'ben-ninh-kieu', 'check_in',
   'Cầu đi bộ Ninh Kiều',
   'Cầu đi bộ khánh thành năm 2016, còn gọi là "cầu tình yêu", đẹp nhất khi lên đèn đổi màu buổi tối.',
   'Ven bến Ninh Kiều, Ninh Kiều', 10.0368, 105.7889,
   null, 'Miễn phí', 'Sau 18:00', null, null, 1),
  ('cho-dem-tay-do', 'food', 'ben-ninh-kieu', 'an_uong',
   'Chợ đêm Tây Đô (chợ đêm Ninh Kiều)',
   'Chợ đêm sát bến Ninh Kiều với nhiều hàng ăn vặt, đồ nướng, trái cây.',
   'Khu vực đường Hai Bà Trưng – Nguyễn Thái Học – Trần Phú, Ninh Kiều', 10.0318, 105.7866,
   'Từ khoảng 16:00 đến khuya', null, null, 'Đồ nướng, ăn vặt', 'Bình dân', 2),
  ('nem-nuong-thanh-van', 'food', 'ben-ninh-kieu', 'an_uong',
   'Nem nướng Thanh Vân',
   'Quán nem nướng lâu năm ở trung tâm, cách bến Ninh Kiều vài trăm mét.',
   '17 Đại lộ Hòa Bình, Ninh Kiều', 10.0334, 105.7836,
   null, null, null, 'Nem nướng', 'Bình dân', 3),

  -- Cụm Chợ nổi Cái Răng
  ('hu-tieu-sau-hoai', 'food', 'cho-noi-cai-rang', 'an_uong',
   'Hủ tiếu Sáu Hoài (lò hủ tiếu)',
   'Lò hủ tiếu truyền thống, xem làm hủ tiếu thủ công và ăn tại chỗ; thường được ghép trong tour chợ nổi.',
   '476/14 Lộ Vòng Cung, An Bình, Ninh Kiều', 10.0128, 105.7400,
   null, null, null, 'Hủ tiếu, pizza hủ tiếu', 'Bình dân', 1),
  ('lau-mam-da-ly', 'food', 'cho-noi-cai-rang', 'an_uong',
   'Lẩu mắm Dạ Lý',
   'Quán lẩu mắm nổi tiếng, hợp đi nhóm sau chuyến chợ nổi.',
   '89 đường 3 Tháng 2, Hưng Lợi, Ninh Kiều', 10.0185, 105.7650,
   null, null, null, 'Lẩu mắm', '500.000–600.000 đ/nồi', 2),

  -- Cụm Đình Bình Thủy
  ('nha-co-binh-thuy', 'checkin', 'dinh-binh-thuy', 'check_in',
   'Nhà cổ Bình Thủy',
   'Nhà cổ của gia tộc họ Dương xây năm 1870, kiến trúc Pháp kết hợp Việt; từng là bối cảnh nhiều bộ phim nổi tiếng.',
   'Đường Bùi Hữu Nghĩa, Bình Thủy', 10.0725, 105.7480,
   '8:00–12:00, 14:00–18:00', '15.000 đ', 'Buổi sáng', null, null, 1),
  ('bo-tung-xeo-nu-nhi-hong', 'food', 'dinh-binh-thuy', 'an_uong',
   'Bò tùng xẻo Nữ Nhi Hồng',
   'Bò nướng trên bếp than tại bàn, ăn kèm rượu Nữ Nhi Hồng.',
   '202 Võ Văn Kiệt, An Thới, Bình Thủy', 10.0525, 105.7600,
   null, null, null, 'Bò tùng xẻo', 'Tầm trung', 2)
) as v(slug, type, parent_slug, category_code, name, description, address, lat, lng,
       open_hours, ticket_price, best_time, signature_dish, price_range, sort_order)
on conflict (slug) do update set
  type = excluded.type, parent_id = excluded.parent_id, category_id = excluded.category_id,
  name = excluded.name, description = excluded.description, address = excluded.address,
  location = excluded.location, open_hours = excluded.open_hours,
  ticket_price = excluded.ticket_price, best_time = excluded.best_time,
  signature_dish = excluded.signature_dish, price_range = excluded.price_range,
  sort_order = excluded.sort_order;

-- ---------------------------------------------------------------------
-- Món ăn + quán bán món đó
-- ---------------------------------------------------------------------
insert into public.dishes (slug, name, description) values
  ('nem-nuong',   '{"vi": "Nem nướng",   "en": "Grilled pork sausage"}', '{"vi": "Nem heo nướng than, cuốn bánh tráng với rau sống."}'),
  ('hu-tieu',     '{"vi": "Hủ tiếu",     "en": "Hu tieu noodle soup"}',  '{"vi": "Sợi hủ tiếu làm từ gạo, đặc sản miền Tây."}'),
  ('lau-mam',     '{"vi": "Lẩu mắm",     "en": "Fermented fish hotpot"}','{"vi": "Lẩu nấu từ mắm cá linh, cá sặc, ăn kèm nhiều loại rau."}'),
  ('bo-tung-xeo', '{"vi": "Bò tùng xẻo", "en": "Table-grilled beef"}',   '{"vi": "Thịt bò nướng tại bàn trên bếp than."}')
on conflict (slug) do update set name = excluded.name, description = excluded.description;

insert into public.place_dishes (place_id, dish_id, is_signature)
select p.id, d.id, true
from (values
  ('nem-nuong-thanh-van',     'nem-nuong'),
  ('hu-tieu-sau-hoai',        'hu-tieu'),
  ('lau-mam-da-ly',           'lau-mam'),
  ('bo-tung-xeo-nu-nhi-hong', 'bo-tung-xeo')
) as v(place_slug, dish_slug)
join public.places p on p.slug = v.place_slug
join public.dishes d on d.slug = v.dish_slug
on conflict (place_id, dish_id) do nothing;

-- Kiểm tra nhanh: phải ra 10 dòng (3 chính + 7 phụ)
select type, parent_slug, name, lat, lng from public.places_view order by parent_slug nulls first, sort_order;
