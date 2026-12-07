# Học RAG qua CầnThơ Go — Bước 1–2: Chỉ mục & tìm kiếm lai

## Khái niệm
- **Embedding**: biến một đoạn văn thành vector số (768 chiều). Hai đoạn
  cùng nghĩa → hai vector gần nhau (khoảng cách cosine nhỏ), dù khác chữ:
  "ăn sáng trên sông" ≈ "hủ tiếu trên ghe chợ nổi".
- **Chunking**: chia tài liệu thành mẩu ngắn, mỗi mẩu một chủ đề. Ở đây mỗi
  địa điểm có tối đa 3 chunk: `overview` (giới thiệu), `visit` (giờ, giá vé,
  mẹo), `food` (món, giá). Chunk một chủ đề → vector "sắc", tìm chính xác hơn.
- **Hai vai của embedding**: tài liệu embed với `RETRIEVAL_DOCUMENT` (kèm tiêu
  đề), câu hỏi embed với `RETRIEVAL_QUERY` → câu hỏi ngắn vẫn khớp đoạn dài.
- **HNSW**: chỉ mục láng giềng gần đúng; không so với từng vector mà đi theo
  đồ thị nhiều tầng → nhanh với hàng triệu vector, đổi lại có thể sót rất ít.
- **Full-text search**: khớp từ khóa chính xác, tốt cho tên riêng ("Sáu Hoài")
  mà vector đôi khi bỏ lỡ. Bỏ dấu (`unaccent`) để "hu tieu" khớp "hủ tiếu".
- **Metadata filter**: lọc theo loại điểm và **bán kính (PostGIS)** TRƯỚC khi
  xếp hạng — thứ RAG thông thường không có, rất hợp app du lịch.
- **Reciprocal Rank Fusion (RRF)**: trộn hai bảng xếp hạng không cùng thang
  điểm: `điểm = 1/(60 + hạng_vector) + 1/(60 + hạng_từ_khóa)`. Chunk đứng cao ở
  cả hai bảng → điểm cao nhất. Không cần chuẩn hóa điểm, rất bền.
- **Cập nhật tăng dần**: mỗi chunk lưu `content_hash`; chạy lại `index` chỉ
  embed chunk mới/đổi nội dung → tiết kiệm lượt gọi API.

## Thí nghiệm nên làm (ghi lại kết quả cho báo cáo)
| Câu truy vấn | Kỳ vọng | Quan sát vector_rank / keyword_rank |
|---|---|---|
| "Sáu Hoài" | Từ khóa thắng (tên riêng) | |
| "ăn sáng trên sông" | Vector thắng (không trùng chữ nào) | |
| "hu tieu" (không dấu) | Từ khóa vẫn khớp nhờ unaccent | |
| "quán ăn" + lat/lng Bến Ninh Kiều + radius 2000 + type food | Chỉ quán cụm Ninh Kiều | |
| "chỗ chụp ảnh đẹp buổi tối" | Cầu đi bộ, Bến Ninh Kiều | |

## Bước tiếp theo
3. Agentic RAG: đưa `search_knowledge_hybrid` thành **công cụ** cho Gemini
   (function calling) — model tự quyết định khi nào tìm, tìm gì, lọc ở đâu.
4. Semantic cache dùng chung embedding câu hỏi.
5. So sánh 3 cách trên bộ 20 câu: nhồi prompt vs hybrid RAG vs agentic.
