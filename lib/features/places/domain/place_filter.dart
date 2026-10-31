import 'place.dart';

/// Bỏ dấu tiếng Việt + chữ thường, để tìm "ben ninh kieu" vẫn ra "Bến Ninh Kiều".
String normalizeVi(String input) {
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    // Bỏ dấu dạng "tổ hợp" (một số bàn phím gõ ra ký tự + dấu riêng)
    if (rune >= 0x0300 && rune <= 0x036F) continue;
    final ch = String.fromCharCode(rune);
    buffer.write(_viMap[ch] ?? ch);
  }
  return buffer.toString();
}

const _viGroups = {
  'a': 'àáạảãâầấậẩẫăằắặẳẵ',
  'e': 'èéẹẻẽêềếệểễ',
  'i': 'ìíịỉĩ',
  'o': 'òóọỏõôồốộổỗơờớợởỡ',
  'u': 'ùúụủũưừứựửữ',
  'y': 'ỳýỵỷỹ',
  'd': 'đ',
};

final Map<String, String> _viMap = {
  for (final e in _viGroups.entries)
    for (final ch in e.value.split('')) ch: e.key,
};

/// Chuỗi dùng để tìm kiếm của một điểm: tên, món, địa chỉ, loại hình.
String _searchText(Place p) => normalizeVi([
      p.name,
      p.signatureDish,
      p.address,
      p.category,
    ].whereType<String>().join(' '));

/// Lọc và sắp xếp danh sách điểm.
///
/// - [query]: mọi từ đều phải xuất hiện (không phân biệt dấu, hoa thường).
/// - [type]: null = tất cả loại.
/// - Thứ tự kết quả: theo cụm — địa điểm chính, rồi các điểm phụ của nó.
///   Điểm phụ khớp vẫn hiện dù địa điểm chính không khớp.
List<Place> filterPlaces(
  List<Place> all, {
  String query = '',
  PlaceType? type,
}) {
  final words = normalizeVi(query)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();

  bool matches(Place p) {
    if (type != null && p.type != type) return false;
    if (words.isEmpty) return true;
    final text = _searchText(p);
    return words.every(text.contains);
  }

  final mains = all.where((p) => p.isMain).toList();
  final mainIds = mains.map((m) => m.id).toSet();
  final result = <Place>[];

  for (final m in mains) {
    if (matches(m)) result.add(m);
    result.addAll(all.where((c) => c.parentId == m.id && matches(c)));
  }
  // Điểm phụ có parentId không tồn tại (dữ liệu lỗi) — vẫn hiển thị ở cuối
  result.addAll(all.where(
    (p) => !p.isMain && !mainIds.contains(p.parentId) && matches(p),
  ));
  return result;
}

/// Đếm số kết quả theo từng loại (cho nhãn của chip lọc).
Map<PlaceType, int> countByType(List<Place> places) {
  final counts = {for (final t in PlaceType.values) t: 0};
  for (final p in places) {
    counts[p.type] = counts[p.type]! + 1;
  }
  return counts;
}
