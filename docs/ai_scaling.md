# Trợ lý AI — Hiệu năng & công suất (giai đoạn 1)

## Vấn đề khi mở rộng
Bản đầu: mỗi câu hỏi = 1 lần gọi Gemini, không giới hạn, không đo đạc.
Khi nhiều người dùng: (1) tốn hạn mức/chi phí cho câu hỏi lặp lại,
(2) một người có thể dùng hết hạn mức chung, (3) Gemini quá tải là chatbot
"chết" hẳn, (4) không có số liệu để biết hệ thống đang chạy thế nào.

## Giải pháp (Edge Function `chat` + bảng `ai_*` trong Postgres)

| Tầng | Kỹ thuật | Tác dụng |
|---|---|---|
| Giới hạn tần suất | Đếm theo cửa sổ thời gian (`ai_hit_rate_limit`, 1 câu SQL nguyên tử), theo người dùng (băm IP) và ngân sách chung/ngày | Công bằng giữa người dùng; không vượt hạn mức miễn phí |
| Bộ nhớ đệm câu trả lời | `ai_response_cache`, khóa = băm(câu hỏi chuẩn hóa + phiên bản dữ liệu), hết hạn 24h | Câu hỏi phổ biến trả lời tức thì, 0 token; dữ liệu đổi → cache tự vô hiệu |
| Gộp yêu cầu trùng | Map các lời gọi đang chạy trong instance | Nhiều người hỏi cùng lúc → 1 lần gọi Gemini |
| Model dự phòng | Danh sách model theo ưu tiên; 429/5xx/timeout → model kế tiếp; ngân sách thời gian tổng 45s | Chịu lỗi khi một model quá tải |
| Quan sát | `ai_request_log` + view `ai_daily_stats` (p50/p95, tỉ lệ cache, token, lỗi) | Có số liệu để tối ưu và đưa vào báo cáo |

Ghi log và cache chạy sau khi đã trả lời (không cộng vào thời gian chờ).
Lỗi hạ tầng vận hành (bảng/rpc) không làm hỏng chatbot (fail-open).

## Cách đo
- `dart run tool/load_test.dart 40 10` → p50/p95, tỉ lệ thành công, số lượt trúng cache.
- SQL: `select * from ai_daily_stats;`

## Giai đoạn tiếp theo
Semantic cache (pgvector + embedding: câu hỏi cùng nghĩa khác chữ), streaming,
định tuyến model theo độ khó câu hỏi, đăng nhập để giới hạn theo tài khoản,
nút 👍/👎 + bộ đánh giá tự động.
