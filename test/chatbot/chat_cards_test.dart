import 'package:cantho_go/features/chatbot/domain/open_hours.dart';
import 'package:cantho_go/features/chatbot/domain/place_mentions.dart';
import 'package:cantho_go/features/places/domain/place.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

Place _p(String id, String name) => Place(
      id: id,
      type: PlaceType.food,
      name: name,
      description: '',
      location: const LatLng(10, 105),
    );

/// Giờ Việt Nam hh:mm → DateTime UTC tương ứng.
DateTime _vn(int h, int m) => DateTime.utc(2026, 12, 7, h - 7, m);

void main() {
  group('placesMentioned', () {
    final candidates = [
      _p('hu-tieu-sau-hoai', 'Hủ tiếu Sáu Hoài (lò hủ tiếu)'),
      _p('lau-mam-da-ly', 'Lẩu mắm Dạ Lý'),
      _p('cho-dem-tay-do', 'Chợ đêm Tây Đô (chợ đêm Ninh Kiều)'),
    ];

    test('chỉ giữ địa điểm có tên trong câu trả lời, theo thứ tự xuất hiện',
        () {
      const reply = 'Bạn thử Lẩu mắm Dạ Lý, hoặc hủ tiếu Sáu Hoài gần đó.';
      expect(placesMentioned(reply, candidates).map((p) => p.id),
          ['lau-mam-da-ly', 'hu-tieu-sau-hoai']);
    });

    test('không nhắc địa điểm nào → rỗng', () {
      expect(
          placesMentioned('Mình chưa có thông tin này.', candidates), isEmpty);
    });
  });

  group('isOpenAt', () {
    test('hai ca trong ngày', () {
      const h = '8:00–12:00, 14:00–18:00';
      expect(isOpenAt(h, _vn(9, 0)), isTrue);
      expect(isOpenAt(h, _vn(13, 0)), isFalse);
    });

    test('"Từ ... hết khoảng ..." và "đến khuya"', () {
      expect(
          isOpenAt('Từ 12:00, thường hết khoảng 14:00', _vn(12, 30)), isTrue);
      expect(
          isOpenAt('Từ 12:00, thường hết khoảng 14:00', _vn(15, 0)), isFalse);
      expect(isOpenAt('Từ khoảng 16:00 đến khuya', _vn(20, 0)), isTrue);
    });

    test('cả ngày / không có dữ liệu', () {
      expect(isOpenAt('Cả ngày', _vn(3, 0)), isTrue);
      expect(isOpenAt(null, _vn(3, 0)), isNull);
      expect(isOpenAt('Liên hệ trước', _vn(3, 0)), isNull);
    });
  });
}
