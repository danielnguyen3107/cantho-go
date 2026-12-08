import 'package:cantho_go/features/itinerary/domain/itinerary.dart';
import 'package:cantho_go/features/places/data/mock_places.dart';
import 'package:cantho_go/features/places/domain/place.dart';
import 'package:cantho_go/features/places/domain/time_ranges.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kiểm tra bất biến chung cho MỌI lịch trình: không chồng giờ, nằm trong
/// khung chuyến đi, mỗi điểm một lần, đúng giờ mở cửa (nếu có dữ liệu).
void expectValid(Itinerary it) {
  final req = it.request;
  var prevEnd = req.startMinute;
  final seen = <String>{};
  for (final s in it.stops) {
    expect(s.start, greaterThanOrEqualTo(prevEnd),
        reason: 'chồng giờ tại ${s.place?.id}');
    expect(s.end, lessThanOrEqualTo(req.endMinute));
    prevEnd = s.end;
    final p = s.place;
    if (p == null) continue;
    expect(seen.add(p.id), isTrue, reason: 'lặp ${p.id}');
    final open = parseTimeRanges(p.openHours);
    if (open != null) {
      expect(open.any((r) => s.start >= r.$1 && s.end <= r.$2), isTrue,
          reason: '${p.id} ngoài giờ mở cửa');
    }
  }
}

Stop stopOf(Itinerary it, String id) =>
    it.stops.firstWhere((s) => s.place?.id == id);

void main() {
  group('parseTimeRanges', () {
    test('các dạng chữ trong dữ liệu', () {
      expect(parseTimeRanges('8:00–12:00, 14:00–18:00'),
          [(480, 720), (840, 1080)]);
      expect(parseTimeRanges('Sau 18:00'), [(1080, 1440)]);
      expect(parseTimeRanges('Từ khoảng 16:00 đến khuya'), [(960, 1440)]);
      expect(parseTimeRanges('Buổi sáng'), [(360, 660)]);
      expect(parseTimeRanges('Cả ngày'), [(0, 1440)]);
      expect(parseTimeRanges(null), isNull);
    });
  });

  group('buildItinerary', () {
    test(
        'nửa ngày từ 5:00, sông nước: chợ nổi trong khung 5:30–7:30, rồi ăn sáng gần đó',
        () {
      final it = buildItinerary(
        const ItineraryRequest(
          length: TripLength.halfDay,
          interests: {Interest.river},
          startMinute: 5 * 60,
        ),
        mockPlaces,
      );
      expectValid(it);
      final market = stopOf(it, 'cho-noi-cai-rang');
      expect(market.start, inInclusiveRange(330, 450));
      final breakfast = it.stops.firstWhere((s) => s.kind == StopKind.meal);
      expect(breakfast.place!.parentId, 'cho-noi-cai-rang');
      expect(it.warnings, isEmpty);
    });

    test(
        '1 ngày đủ mọi nơi: Bến Ninh Kiều buổi tối, cầu đi bộ ngay sau, có 3 bữa',
        () {
      final it = buildItinerary(
        const ItineraryRequest(length: TripLength.fullDay, startMinute: 5 * 60),
        mockPlaces,
      );
      expectValid(it);
      final wharf = stopOf(it, 'ben-ninh-kieu');
      expect(wharf.start, greaterThanOrEqualTo(17 * 60));
      final bridge = stopOf(it, 'cau-di-bo-ninh-kieu');
      expect(bridge.start, greaterThanOrEqualTo(wharf.end));
      expect(it.stops.where((s) => s.kind == StopKind.meal), hasLength(3));
      expect(it.warnings, isEmpty);
    });

    test(
        'bắt đầu 8:00 thì không kịp chợ nổi → có cảnh báo, các điểm khác vẫn xếp',
        () {
      final it = buildItinerary(
        const ItineraryRequest(length: TripLength.fullDay, startMinute: 8 * 60),
        mockPlaces,
      );
      expectValid(it);
      expect(it.stops.any((s) => s.place?.id == 'cho-noi-cai-rang'), isFalse);
      expect(it.warnings.single, contains('Chợ nổi Cái Răng'));
      expect(it.stops.any((s) => s.place?.id == 'dinh-binh-thuy'), isTrue);
    });

    test('check-in luôn sau điểm chính cùng cụm', () {
      final it = buildItinerary(
        const ItineraryRequest(length: TripLength.fullDay, startMinute: 5 * 60),
        mockPlaces,
      );
      for (final s
          in it.stops.where((s) => s.place?.type == PlaceType.checkin)) {
        final parent = stopOf(it, s.place!.parentId!);
        expect(s.start, greaterThanOrEqualTo(parent.end));
      }
    });

    test('bỏ một điểm rồi xếp lại → điểm đó không còn, lịch vẫn hợp lệ', () {
      const req =
          ItineraryRequest(length: TripLength.fullDay, startMinute: 5 * 60);
      final it = buildItinerary(
          req.copyWith(excluded: {'dinh-binh-thuy'}), mockPlaces);
      expectValid(it);
      expect(it.stops.any((s) => s.place?.id == 'dinh-binh-thuy'), isFalse);
      // Nhà cổ là check-in của cụm Đình → cũng không xếp khi bỏ Đình.
      expect(it.stops.any((s) => s.place?.id == 'nha-co-binh-thuy'), isFalse);
    });

    test('nửa ngày lịch sử bằng ô tô: Đình rồi Nhà cổ, kết thúc trong 5 tiếng',
        () {
      final it = buildItinerary(
        const ItineraryRequest(
          length: TripLength.halfDay,
          interests: {Interest.history},
          startMinute: 8 * 60,
          transport: Transport.car,
        ),
        mockPlaces,
      );
      expectValid(it);
      final ids = [for (final s in it.placeStops) s.place!.id];
      expect(ids.indexOf('dinh-binh-thuy'),
          lessThan(ids.indexOf('nha-co-binh-thuy')));
      expect(it.stops.last.end, lessThanOrEqualTo(13 * 60));
    });
  });
}
