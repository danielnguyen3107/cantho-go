import '../domain/place.dart';
import 'mock_places.dart';

/// "Hợp đồng" truy cập dữ liệu địa điểm (Repository pattern).
/// Giao diện chỉ biết lớp này, không biết dữ liệu đến từ Mock hay Supabase.
abstract class PlaceRepository {
  /// Tất cả điểm (chính + phụ) — dùng cho tìm kiếm, lọc.
  Future<List<Place>> getAll();
  Future<List<Place>> getMainPlaces();
  Future<List<Place>> getChildren(String parentId);
  Future<Place?> getById(String id);
}

/// Dữ liệu giả: dùng khi chưa cấu hình Supabase, và khi chạy test.
class MockPlaceRepository implements PlaceRepository {
  final List<Place> _all = mockPlaces;

  Future<T> _delay<T>(T value) =>
      Future.delayed(const Duration(milliseconds: 300), () => value);

  @override
  Future<List<Place>> getAll() => _delay(List.of(_all));

  @override
  Future<List<Place>> getMainPlaces() =>
      _delay(_all.where((p) => p.isMain).toList());

  @override
  Future<List<Place>> getChildren(String parentId) =>
      _delay(_all.where((p) => p.parentId == parentId).toList());

  @override
  Future<Place?> getById(String id) =>
      _delay(_all.where((p) => p.id == id).firstOrNull);
}
