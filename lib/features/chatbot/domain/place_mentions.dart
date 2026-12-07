import '../../places/domain/place.dart';

/// Tên "lõi" để so khớp: bỏ phần chú thích trong ngoặc, viết thường.
/// "Hủ tiếu Sáu Hoài (lò hủ tiếu)" → "hủ tiếu sáu hoài".
String _coreName(String name) => name.split('(').first.trim().toLowerCase();

/// Chọn các địa điểm THỰC SỰ được nhắc trong câu trả lời, theo thứ tự xuất hiện.
///
/// Công cụ của trợ lý có thể tra ra nhiều địa điểm hơn số mà câu trả lời nhắc
/// tới (vd tìm 5 đoạn nhưng chỉ nói 2 quán) → chỉ hiện thẻ cho địa điểm có tên
/// xuất hiện trong [reply], để thẻ luôn khớp với nội dung người dùng đang đọc.
List<Place> placesMentioned(String reply, List<Place> candidates) {
  final text = reply.toLowerCase();
  final hits = <(int, Place)>[];
  for (final p in candidates) {
    final i = text.indexOf(_coreName(p.name));
    if (i >= 0) hits.add((i, p));
  }
  hits.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final h in hits) h.$2];
}
