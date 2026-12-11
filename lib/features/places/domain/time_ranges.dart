/// Đọc khung giờ viết bằng chữ trong dữ liệu (giờ mở cửa, thời điểm nên đi)
/// thành danh sách khoảng [phút bắt đầu, phút kết thúc) trong ngày.
///
/// Hỗ trợ: "8:00–12:00, 14:00–18:00", "Khoảng 5:00–9:00", "Cả ngày",
/// "Từ 12:00, thường hết khoảng 14:00", "Từ khoảng 16:00 đến khuya",
/// "Sau 18:00", "Buổi sáng" / "Buổi chiều" / "Buổi tối".
/// Trả null khi không có dữ liệu hoặc không đọc được — không đoán bừa.
List<(int, int)>? parseTimeRanges(String? text) {
  if (text == null || text.trim().isEmpty) return null;
  final t = text.toLowerCase();
  if (RegExp(r'cả ngày|24/24|24h').hasMatch(t)) return [(0, 24 * 60)];
  int toMin(String h, String? m) => int.parse(h) * 60 + int.parse(m ?? '0');

  final ranges = <(int, int)>[
    for (final m
        in RegExp(r'(\d{1,2})[:h](\d{2})?\s*[–\-—]\s*(\d{1,2})[:h](\d{2})?')
            .allMatches(t))
      (toMin(m[1]!, m[2]), toMin(m[3]!, m[4])),
  ];
  if (ranges.isEmpty) {
    final from =
        RegExp(r'(?:từ|sau)\D{0,12}?(\d{1,2})[:h](\d{2})?').firstMatch(t);
    final until =
        RegExp(r'(?:hết|đến|tới)[^\d]*(\d{1,2})[:h](\d{2})?').firstMatch(t);
    if (from != null) {
      ranges.add((
        toMin(from[1]!, from[2]),
        until != null ? toMin(until[1]!, until[2]) : 24 * 60,
      ));
    }
  }
  if (ranges.isEmpty) {
    if (t.contains('sáng')) ranges.add((6 * 60, 11 * 60));
    if (t.contains('chiều')) ranges.add((13 * 60, 17 * 60));
    if (t.contains('tối')) ranges.add((18 * 60, 22 * 60));
  }
  return ranges.isEmpty ? null : ranges;
}

/// 330 → "5:30".
String formatMinutes(int minutes) =>
    '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';
