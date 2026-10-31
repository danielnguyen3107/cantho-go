import 'package:cantho_go/features/home/domain/suggestion.dart';
import 'package:cantho_go/features/places/domain/place.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

Place _place(String id, String? bestTime) => Place(
      id: id,
      type: PlaceType.main,
      name: id,
      description: '',
      location: const LatLng(10, 105),
      bestTime: bestTime,
    );

void main() {
  final places = [
    _place('ninh-kieu', '17:00–21:00'),
    _place('cho-noi', '5:30–7:30'),
    _place('dinh', '8:00-10:00'), // gạch ngắn
    _place('khong-gio', 'Buổi sáng'), // không đọc được → bỏ qua
  ];

  DateTime at(int h, int m) => DateTime(2026, 10, 31, h, m);

  group('parseTimeWindow', () {
    test('đọc được gạch dài và gạch ngắn', () {
      expect(parseTimeWindow('17:00–21:00')!.startMin, 17 * 60);
      expect(parseTimeWindow('8:00-10:00')!.endMin, 10 * 60);
    });

    test('chuỗi không phải khung giờ → null', () {
      expect(parseTimeWindow('Buổi sáng'), isNull);
      expect(parseTimeWindow(null), isNull);
    });

    test('in lại đúng định dạng', () {
      expect(parseTimeWindow('5:30–7:30').toString(), '5:30–7:30');
    });
  });

  group('suggestFor', () {
    test('đang trong giờ đẹp → chọn điểm đó, isNow = true', () {
      final s = suggestFor(places, at(6, 0))!;
      expect(s.place.id, 'cho-noi');
      expect(s.isNow, isTrue);
    });

    test('mốc kết thúc không tính là "đang trong giờ"', () {
      final s = suggestFor(places, at(7, 30))!;
      expect(s.place.id, 'dinh'); // 8:00 là khung gần nhất sắp tới
      expect(s.isNow, isFalse);
    });

    test('giữa trưa → gợi ý điểm buổi tối sắp tới', () {
      final s = suggestFor(places, at(12, 0))!;
      expect(s.place.id, 'ninh-kieu');
      expect(s.isNow, isFalse);
    });

    test('sau 21:00 → vòng sang sáng hôm sau (chợ nổi)', () {
      final s = suggestFor(places, at(22, 0))!;
      expect(s.place.id, 'cho-noi');
      expect(s.isNow, isFalse);
    });

    test('không có dữ liệu khung giờ → null', () {
      expect(suggestFor([_place('x', null)], at(9, 0)), isNull);
    });
  });

  test('greetingFor', () {
    expect(greetingFor(at(7, 0)), 'Chào buổi sáng');
    expect(greetingFor(at(12, 0)), 'Chào buổi trưa');
    expect(greetingFor(at(15, 0)), 'Chào buổi chiều');
    expect(greetingFor(at(20, 0)), 'Chào buổi tối');
  });
}
