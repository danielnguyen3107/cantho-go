import 'package:cantho_go/features/itinerary/data/saved_itinerary_repository.dart';
import 'package:cantho_go/features/itinerary/domain/itinerary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final item = SavedItinerary(
    id: '1',
    title: '1 ngày: Sông nước',
    createdAt: DateTime(2026, 12, 8, 9),
    request: const ItineraryRequest(
      length: TripLength.fullDay,
      interests: {Interest.river, Interest.food},
      startMinute: 300,
      transport: Transport.car,
      excluded: {'dinh-binh-thuy'},
    ),
  );

  test('lưu rồi đọc lại giữ nguyên yêu cầu', () {
    final back = decodeSaved(encodeSaved([item])).single;
    expect(back.id, '1');
    expect(back.title, item.title);
    expect(back.createdAt, item.createdAt);
    expect(back.request.length, TripLength.fullDay);
    expect(back.request.interests, {Interest.river, Interest.food});
    expect(back.request.startMinute, 300);
    expect(back.request.transport, Transport.car);
    expect(back.request.excluded, {'dinh-binh-thuy'});
  });

  test('dữ liệu hỏng không làm app sập', () {
    expect(decodeSaved(null), isEmpty);
    expect(decodeSaved('không phải json'), isEmpty);
    expect(decodeSaved('[{"id":"x"}]'), isEmpty);
  });
}
