/// Đọc chuỗi giờ mở cửa dạng chữ và cho biết có đang mở tại [at] (giờ Việt Nam).
///
/// Hỗ trợ: "8:00–12:00, 14:00–18:00", "Khoảng 5:00–9:00",
/// "Từ 12:00, thường hết khoảng 14:00", "Từ khoảng 16:00 đến khuya", "Cả ngày".
/// Trả null khi không có dữ liệu hoặc không đọc được (không đoán bừa).
/// Logic này giống công cụ `is_open_now` phía server.
bool? isOpenAt(String? openHours, DateTime at) {
  if (openHours == null || openHours.trim().isEmpty) return null;
  if (RegExp(r'cả ngày|24/24|24h', caseSensitive: false).hasMatch(openHours)) {
    return true;
  }
  final vn = at.toUtc().add(const Duration(hours: 7));
  final now = vn.hour * 60 + vn.minute;
  int toMin(String h, String? m) => int.parse(h) * 60 + int.parse(m ?? '0');

  final ranges = <(int, int)>[
    for (final m
        in RegExp(r'(\d{1,2})[:h](\d{2})?\s*[–\-—]\s*(\d{1,2})[:h](\d{2})?')
            .allMatches(openHours))
      (toMin(m[1]!, m[2]), toMin(m[3]!, m[4])),
  ];
  if (ranges.isEmpty) {
    final from =
        RegExp(r'từ\D{0,12}?(\d{1,2})[:h](\d{2})?', caseSensitive: false)
            .firstMatch(openHours);
    final until = RegExp(r'(?:hết|đến|tới)[^\d]*(\d{1,2})[:h](\d{2})?',
            caseSensitive: false)
        .firstMatch(openHours);
    if (from != null) {
      ranges.add((
        toMin(from[1]!, from[2]),
        until != null ? toMin(until[1]!, until[2]) : 24 * 60,
      ));
    }
  }
  if (ranges.isEmpty) return null;
  return ranges.any((r) => now >= r.$1 && now < r.$2);
}
