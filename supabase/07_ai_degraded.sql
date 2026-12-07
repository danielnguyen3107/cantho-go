-- =====================================================================
-- CầnThơ Go — Thống kê có tính chế độ xuống cấp (degraded). Chạy SAU 05, 06.
-- outcome = 'degraded': Gemini lỗi, trả lời bằng kết quả tìm kiếm lai (RAG).
-- =====================================================================
drop view if exists public.ai_daily_stats;
create view public.ai_daily_stats as
select
  (created_at at time zone 'Asia/Ho_Chi_Minh')::date                         as ngay,
  count(*)                                                                    as tong_luot,
  count(*) filter (where outcome in ('ok', 'cache'))                          as thanh_cong,
  count(*) filter (where outcome = 'degraded')                                as xuong_cap,
  round(100.0 * count(*) filter (where outcome in ('ok','cache','degraded'))
        / nullif(count(*) filter (where outcome <> 'rate_limited'), 0), 1)    as ti_le_co_tra_loi_pct,
  round(100.0 * count(*) filter (where cache_hit) / nullif(count(*), 0), 1)   as ti_le_cache_pct,
  count(*) filter (where outcome = 'rate_limited')                            as bi_gioi_han,
  count(*) filter (where outcome in ('error', 'timeout'))                     as loi,
  percentile_cont(0.5)  within group (order by latency_ms) filter (where outcome = 'ok')       as p50_ms_goi_ai,
  percentile_cont(0.95) within group (order by latency_ms) filter (where outcome = 'ok')       as p95_ms_goi_ai,
  percentile_cont(0.5)  within group (order by latency_ms) filter (where outcome = 'cache')    as p50_ms_cache,
  percentile_cont(0.5)  within group (order by latency_ms) filter (where outcome = 'degraded') as p50_ms_xuong_cap,
  coalesce(sum(prompt_tokens), 0)                                             as token_vao,
  coalesce(sum(output_tokens), 0)                                             as token_ra,
  count(*) filter (where attempts > 1)                                        as lan_dung_model_du_phong
from public.ai_request_log
group by 1
order by 1 desc;

revoke all on public.ai_daily_stats from anon, authenticated;

select * from public.ai_daily_stats;
