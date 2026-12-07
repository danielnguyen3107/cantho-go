-- =====================================================================
-- CầnThơ Go — Hạ tầng RAG lai (Hybrid RAG) trên Postgres
-- Chạy SAU 01–05. Chạy lại được nhiều lần.
--
-- Ý tưởng: mỗi địa điểm được tách thành vài "mẩu tri thức" (chunk) ngắn.
-- Mỗi chunk được tìm theo BA cách, rồi trộn kết quả:
--   1. Ngữ nghĩa  — vector embedding (pgvector, khoảng cách cosine)
--   2. Từ khóa    — full-text search (tên riêng: "Sáu Hoài", "Chợ Sắt")
--   3. Vị trí     — PostGIS: chỉ giữ chunk của điểm trong bán kính (tùy chọn)
-- Trộn hạng bằng Reciprocal Rank Fusion (RRF): điểm = Σ 1/(k + hạng).
-- =====================================================================

create extension if not exists vector with schema extensions;
create extension if not exists unaccent with schema extensions;

-- unaccent() không "immutable" nên không dùng trực tiếp trong cột generated
-- được → bọc lại. Bỏ dấu tiếng Việt để "hu tieu" khớp "hủ tiếu".
create or replace function public.vn_unaccent(t text) returns text
language sql immutable parallel safe
as $$ select extensions.unaccent('extensions.unaccent'::regdictionary, coalesce(t, '')) $$;

-- 1. Bảng mẩu tri thức -------------------------------------------------
create table if not exists public.knowledge_chunks (
  id            bigint generated always as identity primary key,
  place_id      bigint not null references public.places(id) on delete cascade,
  kind          text not null check (kind in ('overview', 'visit', 'food')),
  content       text not null,
  content_hash  text not null,              -- đổi nội dung → embed lại
  embedding     extensions.vector(768),     -- gemini-embedding-001, rút gọn 768 chiều
  fts           tsvector generated always as
                  (to_tsvector('simple', public.vn_unaccent(lower(content)))) stored,
  updated_at    timestamptz not null default now(),
  unique (place_id, kind)
);

-- HNSW: chỉ mục tìm láng giềng gần đúng, nhanh với hàng triệu vector.
create index if not exists knowledge_chunks_embedding_idx
  on public.knowledge_chunks using hnsw (embedding extensions.vector_cosine_ops);
create index if not exists knowledge_chunks_fts_idx
  on public.knowledge_chunks using gin (fts);

-- 2. Tìm kiếm lai -----------------------------------------------------
create or replace function public.search_knowledge_hybrid(
  p_query        text,
  p_embedding    extensions.vector(768),
  p_match_count  integer default 6,
  p_lat          double precision default null,
  p_lng          double precision default null,
  p_radius_m     double precision default null,
  p_type         text default null,      -- 'main' | 'food' | 'checkin' | null
  p_rrf_k        integer default 60
)
returns table (
  chunk_id      bigint,
  place_slug    text,
  place_name    text,
  place_type    text,
  kind          text,
  content       text,
  vector_rank   integer,       -- hạng theo ngữ nghĩa (null = không lọt top)
  keyword_rank  integer,       -- hạng theo từ khóa
  distance_m    double precision,
  rrf_score     double precision
)
language sql stable
set search_path = public, extensions
as $$
  with candidates as (          -- lọc trước theo loại + vị trí (metadata filter)
    select c.id, c.embedding, c.fts, c.kind, c.content,
           p.slug, p.name ->> 'vi' as pname, p.type::text as ptype,
           case when p_lat is not null and p_lng is not null then
             st_distance(p.location, st_makepoint(p_lng, p_lat)::geography)
           end as dist
    from knowledge_chunks c
    join places p on p.id = c.place_id
    where (p_type is null or p.type::text = p_type)
      and (p_radius_m is null or p_lat is null or p_lng is null or
           st_dwithin(p.location, st_makepoint(p_lng, p_lat)::geography, p_radius_m))
  ),
  by_vector as (
    select id, row_number() over (order by embedding <=> p_embedding) as r
    from candidates
    where embedding is not null and p_embedding is not null
    order by embedding <=> p_embedding
    limit 20
  ),
  -- Từ khóa nối bằng OR: câu hỏi tự nhiên có nhiều từ thừa ("nào", "ngon"...),
  -- nếu bắt buộc khớp TẤT CẢ (AND) thì gần như không chunk nào khớp.
  kw as (
    select websearch_to_tsquery('simple',
             regexp_replace(trim(vn_unaccent(lower(p_query))), '\s+', ' or ', 'g')) as q
  ),
  by_keyword as (
    select id, row_number() over (
             order by ts_rank_cd(fts, kw.q) desc
           ) as r
    from candidates, kw
    where fts @@ kw.q
    order by r
    limit 20
  )
  select c.id, c.slug, c.pname, c.ptype, c.kind, c.content,
         v.r::int, k.r::int, c.dist,
         (coalesce(1.0 / (p_rrf_k + v.r), 0) + coalesce(1.0 / (p_rrf_k + k.r), 0))::double precision as rrf_score
  from candidates c
  left join by_vector  v on v.id = c.id
  left join by_keyword k on k.id = c.id
  where v.id is not null or k.id is not null
  order by rrf_score desc
  limit p_match_count;
$$;

-- 3. Quyền: bảng chỉ server ghi; hàm tìm kiếm cho server gọi -----------
alter table public.knowledge_chunks enable row level security;
revoke all on public.knowledge_chunks from anon, authenticated;
revoke execute on function public.search_knowledge_hybrid(text, extensions.vector, integer,
  double precision, double precision, double precision, text, integer) from public, anon, authenticated;
grant execute on function public.search_knowledge_hybrid(text, extensions.vector, integer,
  double precision, double precision, double precision, text, integer) to service_role;

-- Kiểm tra sau khi chạy embed-knowledge:
-- select kind, count(*), count(embedding) as da_embed from knowledge_chunks group by kind;
