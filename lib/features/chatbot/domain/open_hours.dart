import '../../places/domain/time_ranges.dart';

/// Cho biết địa điểm có đang mở tại [at] (giờ Việt Nam) theo chuỗi giờ mở cửa.
/// Trả null khi không có dữ liệu hoặc không đọc được (không đoán bừa).
/// Logic giống công cụ `is_open_now` phía server.
bool? isOpenAt(String? openHours, DateTime at) {
  final ranges = parseTimeRanges(openHours);
  if (ranges == null) return null;
  final vn = at.toUtc().add(const Duration(hours: 7));
  final now = vn.hour * 60 + vn.minute;
  return ranges.any((r) => now >= r.$1 && now < r.$2);
}
