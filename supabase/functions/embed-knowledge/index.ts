// CầnThơ Go — Edge Function "embed-knowledge": xây chỉ mục RAG + thử tìm kiếm.
//
// Hai chế độ (POST, JSON):
//   { "action": "index" }                     → tạo/cập nhật chunk + embedding
//   { "action": "search", "query": "...",     → thử tìm kiếm lai, xem từng hạng
//     "lat": 10.03, "lng": 105.78, "radius_m": 3000, "type": "food" }
//
// Bảo vệ: header "x-admin-token" phải trùng secret ADMIN_TOKEN (chức năng quản trị).
// Secrets: GEMINI_API_KEY, ADMIN_TOKEN, (tùy chọn) EMBED_MODEL.
// Supabase tự cung cấp: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY.

import { createClient } from "npm:@supabase/supabase-js@2";

const EMBED_MODEL = Deno.env.get("EMBED_MODEL") ?? "gemini-embedding-001";
const DIM = 768; // rút gọn từ 3072 chiều: nhẹ hơn 4 lần, chất lượng giảm rất ít
const db = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body, null, 2), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8" },
  });

async function sha256(text: string) {
  const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

type TaskType = "RETRIEVAL_DOCUMENT" | "RETRIEVAL_QUERY";

/// Gọi Gemini embedding cho nhiều đoạn văn một lần (batch → ít request hơn).
/// RETRIEVAL_DOCUMENT cho tài liệu, RETRIEVAL_QUERY cho câu hỏi: hai "vai" khác
/// nhau giúp câu hỏi ngắn vẫn khớp tốt với đoạn mô tả dài.
async function embed(texts: { text: string; title?: string }[], task: TaskType): Promise<number[][]> {
  const res = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${EMBED_MODEL}:batchEmbedContents`,
    {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": Deno.env.get("GEMINI_API_KEY")!,
      },
      body: JSON.stringify({
        requests: texts.map((t) => ({
          model: `models/${EMBED_MODEL}`,
          content: { parts: [{ text: t.text }] },
          taskType: task,
          ...(t.title && task === "RETRIEVAL_DOCUMENT" ? { title: t.title } : {}),
          outputDimensionality: DIM,
        })),
      }),
      signal: AbortSignal.timeout(30_000),
    },
  );
  if (!res.ok) throw new Error(`Embedding HTTP ${res.status}: ${(await res.text()).slice(0, 300)}`);
  const data = await res.json();
  return data.embeddings.map((e: { values: number[] }) => e.values);
}

// ------------------------------------------------------ chia địa điểm thành chunk
// Mỗi điểm 2–3 chunk theo "góc hỏi" của du khách: giới thiệu / tham quan / ăn uống.
// Chunk ngắn, một chủ đề → vector "sắc" hơn so với gộp tất cả vào một khối.
type PlaceRow = {
  id: number; slug: string; type: string; name: { vi: string };
  description: { vi?: string }; address: string | null; open_hours: string | null;
  ticket_price: string | null; best_time: string | null; tips: string | null;
  signature_dish: string | null; price_range: string | null;
  parent: { name: { vi: string } } | null; category: { name: { vi: string } } | null;
};

function chunksOf(p: PlaceRow) {
  const name = p.name.vi;
  const where = p.parent ? ` (gần ${p.parent.name.vi})` : "";
  const lines = (pairs: [string, string | null | undefined][]) =>
    pairs.filter(([, v]) => v).map(([k, v]) => `${k}: ${v}`).join("\n");

  const out: { kind: string; content: string }[] = [{
    kind: "overview",
    content: `${name}${where}\n` + lines([
      ["Loại hình", p.category?.name.vi],
      ["Giới thiệu", p.description.vi],
      ["Địa chỉ", p.address],
    ]),
  }];
  const visit = lines([
    ["Giờ mở cửa", p.open_hours], ["Giá vé", p.ticket_price],
    ["Thời điểm nên đi", p.best_time], ["Mẹo", p.tips],
  ]);
  if (visit) out.push({ kind: "visit", content: `${name} — thông tin tham quan\n${visit}` });
  const food = lines([["Món nổi bật", p.signature_dish], ["Khoảng giá", p.price_range]]);
  if (food) out.push({ kind: "food", content: `${name} — ăn uống\n${food}` });
  return out;
}

async function buildIndex() {
  const { data: places, error } = await db
    .from("places")
    .select(`id, slug, type, name, description, address, open_hours, ticket_price,
             best_time, tips, signature_dish, price_range,
             parent:parent_id(name), category:category_id(name)`);
  if (error) throw new Error(error.message);

  const { data: existing } = await db.from("knowledge_chunks")
    .select("place_id, kind, content_hash, embedding");
  const known = new Map(
    (existing ?? []).map((r) => [`${r.place_id}:${r.kind}`, r]),
  );

  // Chỉ embed chunk MỚI hoặc ĐỔI NỘI DUNG → tiết kiệm lượt gọi (cập nhật tăng dần).
  const todo: { place_id: number; kind: string; content: string; content_hash: string; title: string }[] = [];
  let unchanged = 0;
  for (const p of places as unknown as PlaceRow[]) {
    for (const c of chunksOf(p)) {
      const hash = (await sha256(c.content)).slice(0, 16);
      const old = known.get(`${p.id}:${c.kind}`);
      if (old && old.content_hash === hash && old.embedding) { unchanged++; continue; }
      todo.push({ place_id: p.id, kind: c.kind, content: c.content, content_hash: hash, title: p.name.vi });
    }
  }

  for (let i = 0; i < todo.length; i += 50) {
    const batch = todo.slice(i, i + 50);
    const vectors = await embed(batch.map((b) => ({ text: b.content, title: b.title })), "RETRIEVAL_DOCUMENT");
    const rows = batch.map((b, j) => ({
      place_id: b.place_id, kind: b.kind, content: b.content,
      content_hash: b.content_hash, embedding: JSON.stringify(vectors[j]),
      updated_at: new Date().toISOString(),
    }));
    const { error: e } = await db.from("knowledge_chunks").upsert(rows, { onConflict: "place_id,kind" });
    if (e) throw new Error(e.message);
  }
  return { places: places?.length ?? 0, embedded: todo.length, unchanged };
}

async function search(body: Record<string, unknown>) {
  const query = String(body.query ?? "").trim();
  if (!query) throw new Error("Thiếu query");
  const t0 = Date.now();
  const [qv] = await embed([{ text: query }], "RETRIEVAL_QUERY");
  const tEmbed = Date.now() - t0;
  const { data, error } = await db.rpc("search_knowledge_hybrid", {
    p_query: query,
    p_embedding: JSON.stringify(qv),
    p_match_count: Number(body.k ?? 6),
    p_lat: body.lat ?? null, p_lng: body.lng ?? null,
    p_radius_m: body.radius_m ?? null, p_type: body.type ?? null,
  });
  if (error) throw new Error(error.message);
  return { query, embed_ms: tEmbed, search_ms: Date.now() - t0 - tEmbed, results: data };
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "Chỉ hỗ trợ POST" }, 405);
  const token = Deno.env.get("ADMIN_TOKEN");
  if (!token || req.headers.get("x-admin-token") !== token) {
    return json({ error: "Không có quyền" }, 401);
  }
  try {
    const body = await req.json().catch(() => ({}));
    if (body.action === "index") return json(await buildIndex());
    if (body.action === "search") return json(await search(body));
    return json({ error: 'action phải là "index" hoặc "search"' }, 400);
  } catch (e) {
    console.error(e);
    return json({ error: String(e) }, 500);
  }
});
