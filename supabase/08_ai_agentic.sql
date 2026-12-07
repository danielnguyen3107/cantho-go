-- =====================================================================
-- CầnThơ Go — Nhật ký cho chế độ Agentic RAG. Chạy SAU 05–07.
--   mode        'agentic' | 'stuffing'
--   rounds      số vòng model ↔ công cụ
--   tool_calls  danh sách công cụ đã gọi: [{name, args, ms, hits}]
-- =====================================================================
alter table public.ai_request_log add column if not exists mode text;
alter table public.ai_request_log add column if not exists rounds integer;
alter table public.ai_request_log add column if not exists tool_calls jsonb;

-- Cache lưu cả danh sách địa điểm → câu trả lời lấy từ cache vẫn hiện thẻ.
alter table public.ai_response_cache add column if not exists places text[] not null default '{}';
-- Câu trả lời cache từ trước khi có cột này không có địa điểm → xóa để tạo lại.
delete from public.ai_response_cache where places = '{}';

-- So sánh hai chế độ (dùng cho thí nghiệm trong báo cáo)
create or replace view public.ai_mode_stats as
select
  mode,
  count(*)                                                          as so_luot,
  round(avg(latency_ms))                                            as tb_ms,
  percentile_cont(0.5)  within group (order by latency_ms)          as p50_ms,
  percentile_cont(0.95) within group (order by latency_ms)          as p95_ms,
  round(avg(prompt_tokens))                                         as tb_token_vao,
  round(avg(output_tokens))                                         as tb_token_ra,
  round(avg(rounds), 2)                                             as tb_so_vong,
  round(avg(jsonb_array_length(coalesce(tool_calls, '[]'))), 2)     as tb_so_cong_cu
from public.ai_request_log
where outcome = 'ok' and mode is not null
group by mode;

revoke all on public.ai_mode_stats from anon, authenticated;

select * from public.ai_mode_stats;
