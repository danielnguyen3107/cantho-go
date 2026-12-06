import '../../places/domain/place.dart';

/// Khung giờ trong ngày, tính bằng phút kể từ 0:00.
class TimeWindow {
  const TimeWindow(this.startMin, this.endMin);
  final int startMin;
  final int endMin;

  bool contains(int minuteOfDay) =>
      minuteOfDay >= startMin && minuteOfDay < endMin;

  static String _fmt(int m) =>
      '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')}';

  @override
  String toString() => '${_fmt(startMin)}–${_fmt(endMin)}';
}

/// Đọc khung giờ dạng "17:00–21:00" hoặc "5:30-7:30" (chấp nhận cả gạch ngắn và dài).
/// Chuỗi không đúng dạng (vd "Buổi sáng") → null.
TimeWindow? parseTimeWindow(String? text) {
  if (text == null) return null;
  final m =
      RegExp(r'(\d{1,2}):(\d{2})\s*[–-]\s*(\d{1,2}):(\d{2})').firstMatch(text);
  if (m == null) return null;
  int toMin(String h, String mm) => int.parse(h) * 60 + int.parse(mm);
  return TimeWindow(
    toMin(m.group(1)!, m.group(2)!),
    toMin(m.group(3)!, m.group(4)!),
  );
}

/// Kết quả gợi ý: địa điểm + đang trong giờ đẹp hay sắp tới.
class NowSuggestion {
  const NowSuggestion(this.place, this.window, {required this.isNow});
  final Place place;
  final TimeWindow window;
  final bool isNow;
}

/// Gợi ý theo luật (không dùng AI):
/// 1. Có địa điểm đang trong khung giờ đẹp nhất → chọn nó.
/// 2. Không có → chọn địa điểm có khung giờ đẹp sắp tới gần nhất (tính vòng qua ngày hôm sau).
NowSuggestion? suggestFor(List<Place> places, DateTime now) {
  final nowMin = now.hour * 60 + now.minute;
  NowSuggestion? next;
  var shortestWait = 1 << 30;

  for (final p in places) {
    final w = parseTimeWindow(p.bestTime);
    if (w == null) continue;
    if (w.contains(nowMin)) return NowSuggestion(p, w, isNow: true);

    var wait = w.startMin - nowMin;
    if (wait < 0) wait += 24 * 60;
    if (wait < shortestWait) {
      shortestWait = wait;
      next = NowSuggestion(p, w, isNow: false);
    }
  }
  return next;
}

/// Lời chào theo giờ.
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h < 11) return 'Chào buổi sáng';
  if (h < 13) return 'Chào buổi trưa';
  if (h < 18) return 'Chào buổi chiều';
  return 'Chào buổi tối';
}
