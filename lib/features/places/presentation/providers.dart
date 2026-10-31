import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env.dart';
import '../data/place_repository.dart';
import '../data/supabase_place_repository.dart';
import '../domain/place.dart';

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
