import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env.dart';
import '../data/place_repository.dart';
import '../data/supabase_place_repository.dart';
import '../domain/place.dart';
import '../domain/place_filter.dart';

/// Chọn nguồn dữ liệu: có cấu hình Supabase → Supabase, không có → Mock.
/// Giao diện không biết (và không cần biết) đang dùng nguồn nào.
final placeRepositoryProvider = Provider<PlaceRepository>((ref) {
  if (Env.hasSupabase) {
    return SupabasePlaceRepository(Supabase.instance.client);
  }
  return MockPlaceRepository();
});

final mainPlacesProvider = FutureProvider<List<Place>>(
  (ref) => ref.watch(placeRepositoryProvider).getMainPlaces(),
);

final placeByIdProvider = FutureProvider.family<Place?, String>(
  (ref, id) => ref.watch(placeRepositoryProvider).getById(id),
);

final childrenProvider = FutureProvider.family<List<Place>, String>(
  (ref, parentId) => ref.watch(placeRepositoryProvider).getChildren(parentId),
);

/// Cụm đang được chọn trên bản đồ (id địa điểm chính), null = xem toàn bộ.
final selectedClusterProvider = StateProvider<String?>((ref) => null);

/// Điểm cần chỉ đường ngay khi mở bản đồ (bấm "Chỉ đường" ở trang chi tiết).
/// Bản đồ đọc xong thì đặt lại null.
final pendingRouteProvider = StateProvider<String?>((ref) => null);

// ---------------------------------------------------------------------------
// Tìm kiếm & lọc (tab Khám phá)
// ---------------------------------------------------------------------------

/// Tất cả điểm (chính + phụ).
final allPlacesProvider = FutureProvider<List<Place>>(
  (ref) => ref.watch(placeRepositoryProvider).getAll(),
);

/// Từ khóa tìm kiếm người dùng đang gõ.
final placeQueryProvider = StateProvider<String>((ref) => '');

/// Loại đang lọc; null = tất cả.
final placeTypeFilterProvider = StateProvider<PlaceType?>((ref) => null);

/// Kết quả đã lọc theo từ khóa VÀ loại.
final filteredPlacesProvider = Provider<AsyncValue<List<Place>>>((ref) {
  final query = ref.watch(placeQueryProvider);
  final type = ref.watch(placeTypeFilterProvider);
  return ref
      .watch(allPlacesProvider)
      .whenData((all) => filterPlaces(all, query: query, type: type));
});

/// Số kết quả mỗi loại theo từ khóa hiện tại (chưa lọc loại) — hiện trên chip.
final typeCountsProvider = Provider<Map<PlaceType, int>>((ref) {
  final query = ref.watch(placeQueryProvider);
  final all = ref.watch(allPlacesProvider).valueOrNull ?? const <Place>[];
  return countByType(filterPlaces(all, query: query));
});
