-- =====================================================================
-- CầnThơ Go — Hạ tầng vận hành cho trợ lý AI (hiệu năng & công suất)
-- Chạy SAU 01–04. Chạy lại được nhiều lần.
--
--   ai_response_cache  bộ nhớ đệm câu trả lời (giảm gọi Gemini, trả lời tức thì)
--   ai_rate_limit      đếm lượt gọi theo cửa sổ thời gian (chống lạm dụng, giữ hạn mức)
--   ai_request_log     nhật ký từng lượt: độ trễ, model, token, cache, lỗi
--   ai_daily_stats     thống kê theo ngày (p50/p95, tỉ lệ cache, token) → báo cáo
--
-- BẢO MẬT: bật RLS và KHÔNG tạo policy nào → app (publishable key) không đọc/ghi
-- được. Chỉ Edge Function dùng service role (bỏ qua RLS) mới truy cập.
-- =====================================================================

-- 1. Bộ nhớ đệm câu trả lời -------------------------------------------
create table if not exists public.ai_response_cache (
  key         text primary key,          -- sha256(câu hỏi chuẩn hóa + phiên bản dữ liệu)
  question    text not null,             -- câu hỏi đã chuẩn hóa (để xem lại)
  reply       text not null,
  model       text not null,
  hits        integer not null default 0,
  created_at  timestamptz not null default now(),
  expires_at  timestamptz not null
);
create index if not exists ai_response_cache_expires_idx on public.ai_response_cache (expires_at);

-- 2. Giới hạn tần suất -------------------------------------------------
create table if not exists public.ai_rate_limit (
  bucket        text not null,           -- vd 'min:<client>', 'day:<client>', 'global:day'
  window_start  timestamptz not null,
  count         integer not null default 0,
  primary key (bucket, window_start)
);

-- Tăng bộ đếm và cho biết còn được phép không — MỘT câu lệnh, an toàn khi
-- nhiều request đến cùng lúc (không bị "đếm hụt").
create or replace function public.ai_hit_rate_limit(
  p_bucket text, p_limit integer, p_window_seconds integer
) returns boolean
language sql
as $$
  insert into public.ai_rate_limit as r (bucket, window_start, count)
  values (
    p_bucket,
    to_timestamp(floor(extract(epoch from now()) / p_window_seconds) * p_window_seconds),
    1
  )
  on conflict (bucket, window_start) do update set count = r.count + 1
  returning count <= p_limit;
$$;

-- 3. Nhật ký từng lượt gọi --------------------------------------------
create table if not exists public.ai_request_log (
  id             bigint generated always as identity primary key,
  created_at     timestamptz not null default now(),
  client_hash    text,                   -- băm IP, không lưu IP thật
  status         integer not null,       -- mã HTTP trả về app
  outcome        text not null,          -- ok | cache | rate_limited | error | timeout | invalid
  cache_hit      boolean not null default false,
  model          text,
  attempts       integer not null default 0,  -- số model đã thử (fallback)
  latency_ms     integer,                -- tổng thời gian xử lý
  llm_ms         integer,                -- riêng phần chờ Gemini
  prompt_tokens  integer,
  output_tokens  integer,
  error          text
);
create index if not exists ai_request_log_created_idx on public.ai_request_log (created_at);

-- 4. Thống kê theo ngày (giờ Việt Nam) --------------------------------
create or replace view public.ai_daily_stats as
select
  (created_at at time zone 'Asia/Ho_Chi_Minh')::date                         as ngay,
  count(*)                                                                    as tong_luot,
  count(*) filter (where outcome in ('ok', 'cache'))                          as thanh_cong,
  round(100.0 * count(*) filter (where cache_hit) / nullif(count(*), 0), 1)   as ti_le_cache_pct,
  count(*) filter (where outcome = 'rate_limited')                            as bi_gioi_han,
  count(*) filter (where outcome in ('error', 'timeout'))                     as loi,
  percentile_cont(0.5)  within group (order by latency_ms) filter (where outcome = 'ok')    as p50_ms_goi_ai,
  percentile_cont(0.95) within group (order by latency_ms) filter (where outcome = 'ok')    as p95_ms_goi_ai,
  percentile_cont(0.5)  within group (order by latency_ms) filter (where outcome = 'cache') as p50_ms_cache,
  coalesce(sum(prompt_tokens), 0)                                             as token_vao,
  coalesce(sum(output_tokens), 0)                                             as token_ra,
  count(*) filter (where attempts > 1)                                        as lan_dung_model_du_phong
from public.ai_request_log
group by 1
order by 1 desc;

-- 5. Dọn dữ liệu cũ (chạy tay, hoặc đặt lịch bằng pg_cron nếu đã bật) --
create or replace function public.ai_cleanup() returns void
language sql
as $$
  delete from public.ai_response_cache where expires_at < now();
  delete from public.ai_rate_limit     where window_start < now() - interval '2 days';
  delete from public.ai_request_log    where created_at  < now() - interval '30 days';
$$;
-- (Tùy chọn) Database → Extensions → bật pg_cron, rồi:
-- select cron.schedule('ai-cleanup', '17 3 * * *', 'select public.ai_cleanup()');

-- 6. Khóa quyền: chỉ service role ---------------------------------------
alter table public.ai_response_cache enable row level security;
alter table public.ai_rate_limit     enable row level security;
alter table public.ai_request_log    enable row level security;
revoke all on public.ai_response_cache, public.ai_rate_limit, public.ai_request_log,
              public.ai_daily_stats from anon, authenticated;
revoke execute on function public.ai_hit_rate_limit(text, integer, integer) from public, anon, authenticated;
revoke execute on function public.ai_cleanup() from public, anon, authenticated;
grant  execute on function public.ai_hit_rate_limit(text, integer, integer) to service_role;
grant  execute on function public.ai_cleanup() to service_role;

-- Kiểm tra
select * from public.ai_daily_stats;
