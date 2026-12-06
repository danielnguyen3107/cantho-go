import 'package:cantho_go/features/places/domain/place.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> row({Object? images}) => {
        'slug': 'ben-ninh-kieu',
        'type': 'main',
        'name': 'Bến Ninh Kiều',
        'description': '',
        'lat': 10.03,
        'lng': 105.78,
        'images': images,
      };

  group('Place.fromJson – images', () {
    test('không có cột images → danh sách rỗng', () {
      expect(Place.fromJson(row()).images, isEmpty);
    });

    test('đường dẫn được đổi thành URL qua resolveImage', () {
      final p = Place.fromJson(
        row(images: ['ben-ninh-kieu/1.jpg']),
        resolveImage: (path) => 'https://cdn.test/$path',
      );
      expect(p.images, ['https://cdn.test/ben-ninh-kieu/1.jpg']);
    });

    test('URL đầy đủ giữ nguyên, chuỗi rỗng bị bỏ', () {
      final p = Place.fromJson(
        row(images: ['https://a.test/x.jpg', '', 'b/2.jpg']),
        resolveImage: (path) => 'https://cdn.test/$path',
      );
      expect(p.images, ['https://a.test/x.jpg', 'https://cdn.test/b/2.jpg']);
    });
  });
}
