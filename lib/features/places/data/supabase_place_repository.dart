import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/place.dart';
import 'place_repository.dart';

/// Đọc địa điểm từ Supabase, qua view `places_view` (xem supabase/01_schema.sql).
/// View đã "làm phẳng" dữ liệu nên Place.fromJson dùng lại được y nguyên.
class SupabasePlaceRepository implements PlaceRepository {
  SupabasePlaceRepository(this._db);

  final SupabaseClient _db;
  static const _view = 'places_view';

  List<Place> _toPlaces(List<Map<String, dynamic>> rows) =>
      rows.map(Place.fromJson).toList();

  @override
  Future<List<Place>> getAll() async {
    final rows = await _db.from(_view).select().order('sort_order', ascending: true);
    return _toPlaces(rows);
  }

  @override
  Future<List<Place>> getMainPlaces() async {
    final rows = await _db
        .from(_view)
        .select()
        .eq('type', 'main')
        .order('sort_order', ascending: true);
    return _toPlaces(rows);
  }

  @override
  Future<List<Place>> getChildren(String parentId) async {
    final rows = await _db
        .from(_view)
        .select()
        .eq('parent_slug', parentId)
        .order('sort_order', ascending: true);
    return _toPlaces(rows);
  }

  @override
  Future<Place?> getById(String id) async {
    final row = await _db.from(_view).select().eq('slug', id).maybeSingle();
    return row == null ? null : Place.fromJson(row);
  }
}
