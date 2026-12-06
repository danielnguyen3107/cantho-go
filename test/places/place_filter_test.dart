import 'package:cantho_go/features/places/domain/place.dart';
import 'package:cantho_go/features/places/domain/place_filter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

Place _p(
  String id,
  PlaceType type,
  String name, {
  String? parent,
  String? dish,
  String? address,
}) =>
    Place(
      id: id,
      type: type,
      name: name,
      description: '',
      location: const LatLng(10, 105),
      parentId: parent,
      signatureDish: dish,
      address: address,
    );

void main() {
  final all = [
    _p('ben-ninh-kieu', PlaceType.main, 'Bến Ninh Kiều'),
    _p('cho-noi', PlaceType.main, 'Chợ nổi Cái Răng'),
    _p('cau-di-bo', PlaceType.checkin, 'Cầu đi bộ Ninh Kiều',
        parent: 'ben-ninh-kieu'),
    _p('nem', PlaceType.food, 'Nem nướng Thanh Vân',
        parent: 'ben-ninh-kieu',
        dish: 'Nem nướng',
        address: '17 Đại lộ Hòa Bình'),
    _p('hu-tieu', PlaceType.food, 'Hủ tiếu Sáu Hoài',
        parent: 'cho-noi', dish: 'Hủ tiếu'),
  ];

  List<String> ids(List<Place> l) => l.map((p) => p.id).toList();

  group('normalizeVi', () {
    test('bỏ dấu, chữ thường, đ → d', () {
      expect(normalizeVi('Bến Ninh Kiều'), 'ben ninh kieu');
      expect(normalizeVi('ĐÌNH Bình Thủy'), 'dinh binh thuy');
    });

    test('bỏ được dấu dạng tổ hợp (NFD)', () {
      // "ế" gõ thành "e" + dấu mũ (U+0302) + dấu sắc (U+0301)
      expect(normalizeVi('Bến'), 'ben');
    });
  });

  group('filterPlaces', () {
    test('không lọc → giữ đủ, nhóm theo cụm', () {
      expect(ids(filterPlaces(all)),
          ['ben-ninh-kieu', 'cau-di-bo', 'nem', 'cho-noi', 'hu-tieu']);
    });

    test('tìm không dấu vẫn ra kết quả có dấu', () {
      expect(ids(filterPlaces(all, query: 'ninh kieu')),
          ['ben-ninh-kieu', 'cau-di-bo']);
    });

    test('tìm theo món ăn', () {
      expect(ids(filterPlaces(all, query: 'hu tieu')), ['hu-tieu']);
    });

    test('tìm theo địa chỉ', () {
      expect(ids(filterPlaces(all, query: 'hoa binh')), ['nem']);
    });

    test('mọi từ đều phải khớp', () {
      expect(filterPlaces(all, query: 'ninh kieu hu tieu'), isEmpty);
    });

    test('lọc theo loại', () {
      expect(ids(filterPlaces(all, type: PlaceType.food)), ['nem', 'hu-tieu']);
    });

    test('kết hợp từ khóa và loại', () {
      expect(
          ids(filterPlaces(all, query: 'ninh kieu', type: PlaceType.checkin)),
          ['cau-di-bo']);
    });

    test('khoảng trắng thừa không ảnh hưởng', () {
      expect(ids(filterPlaces(all, query: '  NEM   ')), ['nem']);
    });
  });

  test('countByType', () {
    final c = countByType(all);
    expect(c[PlaceType.main], 2);
    expect(c[PlaceType.food], 2);
    expect(c[PlaceType.checkin], 1);
  });
}
