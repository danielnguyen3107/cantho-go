import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../places/presentation/providers.dart';
import '../data/saved_itinerary_repository.dart';
import '../domain/itinerary.dart';

final savedItineraryRepositoryProvider = Provider<SavedItineraryRepository>(
  (ref) => PrefsSavedItineraryRepository(),
);

/// Yêu cầu đang xem (form → màn kết quả). Null = chưa tạo lịch.
final currentRequestProvider = StateProvider<ItineraryRequest?>((ref) => null);

/// Id lịch đã lưu đang mở (để "Lưu" ghi đè thay vì tạo bản mới).
final currentSavedIdProvider = StateProvider<String?>((ref) => null);

/// Lịch trình = hàm thuần của (yêu cầu, dữ liệu địa điểm). Đổi yêu cầu
/// (vd bỏ 1 điểm) → provider tự tính lại → giao diện tự vẽ lại.
final itineraryProvider = Provider<AsyncValue<Itinerary?>>((ref) {
  final req = ref.watch(currentRequestProvider);
  return ref
      .watch(allPlacesProvider)
      .whenData((all) => req == null ? null : buildItinerary(req, all));
});

class SavedItinerariesNotifier extends AsyncNotifier<List<SavedItinerary>> {
  SavedItineraryRepository get _repo =>
      ref.read(savedItineraryRepositoryProvider);

  @override
  Future<List<SavedItinerary>> build() => _repo.getAll();

  Future<void> save(SavedItinerary item) async {
    await _repo.save(item);
    state = AsyncData(await _repo.getAll());
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = AsyncData(await _repo.getAll());
  }
}

final savedItinerariesProvider =
    AsyncNotifierProvider<SavedItinerariesNotifier, List<SavedItinerary>>(
  SavedItinerariesNotifier.new,
);

/// Tên gợi ý khi lưu, vd "1 ngày: Sông nước, Ẩm thực".
String defaultTitle(ItineraryRequest r) {
  final len = r.length == TripLength.halfDay ? 'Nửa ngày' : '1 ngày';
  if (r.interests.isEmpty) return '$len khám phá Cần Thơ';
  return '$len: ${[for (final i in r.interests) i.label].join(', ')}';
}
