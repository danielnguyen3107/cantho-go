-- =====================================================================
-- CầnThơ Go — Lược đồ CSDL (Supabase / PostgreSQL + PostGIS)
-- Chạy file này TRƯỚC, trong Supabase Dashboard → SQL Editor → New query.
-- Chạy lại được nhiều lần (dùng IF NOT EXISTS / OR REPLACE).
-- =====================================================================

-- PostGIS: kiểu dữ liệu địa lý + hàm tính khoảng cách
create extension if not exists postgis with schema extensions;

-- ---------------------------------------------------------------------
-- Kiểu liệt kê: loại điểm
-- ---------------------------------------------------------------------
do $$ begin
  create type public.place_type as enum ('main', 'food', 'checkin');
exception when duplicate_object then null; end $$;

-- ---------------------------------------------------------------------
-- Hàm tự cập nhật cột updated_at
-- ---------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

-- ---------------------------------------------------------------------
-- 1. categories: loại hình (sông nước, lịch sử, ăn uống...)
-- ---------------------------------------------------------------------
create table if not exists public.categories (
  id          smallint generated always as identity primary key,
  code        text not null unique,             -- song_nuoc, lich_su...
  name        jsonb not null,                   -- {"vi": "...", "en": "..."}
  created_at  timestamptz not null default now(),
  constraint categories_name_has_vi check (name ? 'vi')
);

-- ---------------------------------------------------------------------
-- 2. places: địa điểm chính + điểm phụ (quán ăn, check-in)
-- ---------------------------------------------------------------------
create table if not exists public.places (
  id              bigint generated always as identity primary key,
  slug            text not null unique,         -- ben-ninh-kieu (dùng trong app, URL)
  type            public.place_type not null,
  parent_id       bigint references public.places(id) on delete cascade,
  category_id     smallint references public.categories(id),
  name            jsonb not null,               -- {"vi": "...", "en": "..."}
  description     jsonb not null default '{}'::jsonb,
  address         text,
  location        extensions.geography(Point, 4326) not null,
  open_hours      text,
  ticket_price    text,
  best_time       text,
  tips            text,
  signature_dish  text,                         -- chỉ quán ăn
  price_range     text,                         -- chỉ quán ăn
  images          text[] not null default '{}',
  sort_order      smallint not null default 0,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),

  -- Điểm chính KHÔNG có cha; điểm phụ BẮT BUỘC có cha
  constraint places_parent_rule check (
    (type = 'main' and parent_id is null) or
    (type <> 'main' and parent_id is not null)
  ),
  constraint places_name_has_vi check (name ? 'vi')
);

create index if not exists places_location_idx on public.places using gist (location);
create index if not exists places_parent_idx   on public.places (parent_id);
create index if not exists places_type_idx     on public.places (type);

drop trigger if exists places_updated_at on public.places;
create trigger places_updated_at before update on public.places
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------
-- 3. dishes: món ăn đặc sản (dùng cho nhận diện món ăn)
-- ---------------------------------------------------------------------
create table if not exists public.dishes (
  id           bigint generated always as identity primary key,
  slug         text not null unique,            -- hu-tieu, lau-mam...
  name         jsonb not null,
  description  jsonb not null default '{}'::jsonb,
  image        text,
  created_at   timestamptz not null default now(),
  constraint dishes_name_has_vi check (name ? 'vi')
);

-- ---------------------------------------------------------------------
-- 4. place_dishes: quán nào bán món nào (nhiều - nhiều)
-- ---------------------------------------------------------------------
create table if not exists public.place_dishes (
  place_id      bigint not null references public.places(id) on delete cascade,
  dish_id       bigint not null references public.dishes(id) on delete cascade,
  is_signature  boolean not null default false,
  primary key (place_id, dish_id)
);

-- ---------------------------------------------------------------------
-- 5. favorites: yêu thích của người dùng (dùng khi có đăng nhập)
-- ---------------------------------------------------------------------
create table if not exists public.favorites (
  user_id     uuid not null references auth.users(id) on delete cascade,
  place_id    bigint not null references public.places(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, place_id)
);

-- =====================================================================
-- VIEW cho app đọc: "làm phẳng" dữ liệu (tiếng Việt, lat/lng dạng số)
-- security_invoker: view tuân theo RLS của bảng gốc
-- =====================================================================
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
  p.sort_order
from public.places p
left join public.places parent on parent.id = p.parent_id
left join public.categories c  on c.id = p.category_id;

-- =====================================================================
-- HÀM: các điểm trong bán kính (mét) quanh 1 tọa độ, sắp theo khoảng cách
-- App gọi: supabase.rpc('places_nearby', params: {...})
-- =====================================================================
create or replace function public.places_nearby(
  in_lat double precision,
  in_lng double precision,
  radius_m double precision default 1000
)
returns table (slug text, name text, type text, distance_m double precision)
language sql stable security invoker
set search_path = public, extensions
as $$
  select p.slug,
         p.name ->> 'vi',
         p.type::text,
         st_distance(p.location, st_makepoint(in_lng, in_lat)::geography)
  from public.places p
  where st_dwithin(p.location, st_makepoint(in_lng, in_lat)::geography, radius_m)
  order by 4;
$$;

-- =====================================================================
-- BẢO MẬT (Row Level Security)
-- Ai cũng được ĐỌC dữ liệu du lịch; chỉ admin (qua Dashboard) được ghi.
-- favorites: mỗi người chỉ đọc/ghi của chính mình.
-- =====================================================================
alter table public.categories   enable row level security;
alter table public.places       enable row level security;
alter table public.dishes       enable row level security;
alter table public.place_dishes enable row level security;
alter table public.favorites    enable row level security;

drop policy if exists "public read" on public.categories;
create policy "public read" on public.categories   for select to anon, authenticated using (true);
drop policy if exists "public read" on public.places;
create policy "public read" on public.places       for select to anon, authenticated using (true);
drop policy if exists "public read" on public.dishes;
create policy "public read" on public.dishes       for select to anon, authenticated using (true);
drop policy if exists "public read" on public.place_dishes;
create policy "public read" on public.place_dishes for select to anon, authenticated using (true);

drop policy if exists "own favorites" on public.favorites;
create policy "own favorites" on public.favorites
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());
