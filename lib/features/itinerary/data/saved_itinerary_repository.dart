import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/itinerary.dart';

/// Lịch trình đã lưu. Chỉ lưu YÊU CẦU (thời lượng, sở thích, giờ, phương tiện,
/// điểm đã bỏ), không lưu từng chặng: mở lại thì bộ xếp lịch chạy lại trên dữ
/// liệu mới nhất (giờ mở cửa đổi → lịch tự cập nhật, không bị "lịch cũ sai").
class SavedItinerary {
  const SavedItinerary({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.request,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final ItineraryRequest request;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'length': request.length.name,
        'interests': [for (final i in request.interests) i.name],
        'start': request.startMinute,
        'transport': request.transport.name,
        'excluded': request.excluded.toList(),
      };

  factory SavedItinerary.fromJson(Map<String, dynamic> j) => SavedItinerary(
        id: j['id'] as String,
        title: j['title'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        request: ItineraryRequest(
          length: TripLength.values.byName(j['length'] as String),
          interests: {
            for (final n in (j['interests'] as List? ?? const []))
              Interest.values.byName(n as String),
          },
          startMinute: (j['start'] as num).toInt(),
          transport: Transport.values.byName(j['transport'] as String),
          excluded: {
            for (final s in (j['excluded'] as List? ?? const [])) s as String,
          },
        ),
      );
}

/// Kho lịch đã lưu — trên máy (shared_preferences), không cần đăng nhập.
abstract class SavedItineraryRepository {
  Future<List<SavedItinerary>> getAll();
  Future<void> save(SavedItinerary item);
  Future<void> delete(String id);
}

String encodeSaved(List<SavedItinerary> items) =>
    jsonEncode([for (final i in items) i.toJson()]);

/// Đọc an toàn: dữ liệu hỏng (vd đổi cấu trúc giữa các bản app) → bỏ qua mục đó.
List<SavedItinerary> decodeSaved(String? raw) {
  if (raw == null || raw.isEmpty) return [];
  try {
    final list = jsonDecode(raw) as List;
    final out = <SavedItinerary>[];
    for (final e in list) {
      try {
        out.add(SavedItinerary.fromJson(e as Map<String, dynamic>));
      } catch (_) {}
    }
    return out;
  } catch (_) {
    return [];
  }
}

class PrefsSavedItineraryRepository implements SavedItineraryRepository {
  static const _key = 'saved_itineraries_v1';

  @override
  Future<List<SavedItinerary>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final items = decodeSaved(prefs.getString(_key));
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  @override
  Future<void> save(SavedItinerary item) async {
    final prefs = await SharedPreferences.getInstance();
    final items = decodeSaved(prefs.getString(_key))
      ..removeWhere((i) => i.id == item.id)
      ..add(item);
    await prefs.setString(_key, encodeSaved(items));
  }

  @override
  Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final items = decodeSaved(prefs.getString(_key))
      ..removeWhere((i) => i.id == id);
    await prefs.setString(_key, encodeSaved(items));
  }
}
