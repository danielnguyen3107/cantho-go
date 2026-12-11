-- =====================================================================
-- CầnThơ Go — Thời gian tham quan dự kiến (phút) cho F9 Lịch trình.
-- Chạy SAU 01–08. Chạy lại được nhiều lần.
-- =====================================================================
alter table public.places add column if not exists visit_minutes smallint
  check (visit_minutes is null or visit_minutes between 10 and 600);

update public.places set visit_minutes = v.m
from (values
  ('ben-ninh-kieu', 90), ('cau-di-bo-ninh-kieu', 30), ('cho-dem-tay-do', 60),
  ('bun-mam-cho-sat', 45), ('cho-noi-cai-rang', 150), ('hu-tieu-sau-hoai', 45),
  ('lau-mam-da-ly', 75), ('dinh-binh-thuy', 45), ('nha-co-binh-thuy', 45)
) as v(slug, m)
where places.slug = v.slug;

-- Thêm cột vào view app đang đọc (thêm ở CUỐI để create or replace được).
create or replace view public.places_view
with (security_invoker = true) as
select
  p.slug,
  p.type::text                          as type,
  parent.slug                           as parent_slug,
  p.name ->> 'vi'                       as name,
  p.name ->> 'en'                       as name_en,
  coalesce(p.description ->> 'vi', '')  as description,
  p.description ->> 'en'                as description_en,
  p.address,
  c.code                                as category_code,
  c.name ->> 'vi'                       as category,
  extensions.st_y(p.location::extensions.geometry) as lat,
  extensions.st_x(p.location::extensions.geometry) as lng,
  p.open_hours,
  p.ticket_price,
  p.best_time,
  p.tips,
  p.signature_dish,
  p.price_range,
  p.images,
  p.sort_order,
  p.visit_minutes
from public.places p
left join public.places parent on parent.id = p.parent_id
left join public.categories c  on c.id = p.category_id;

select slug, visit_minutes from public.places_view order by sort_order;
