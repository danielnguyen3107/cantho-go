import 'dart:convert';

import 'package:cantho_go/features/map/data/route_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

Map<String, dynamic> _okBody() => {
      'code': 'Ok',
      'routes': [
        {
          'distance': 2500.0,
          'duration': 420.0,
          'geometry': {
            'coordinates': [
              [105.78, 10.03], // GeoJSON: [lng, lat]
              [105.79, 10.04],
            ],
          },
        },
      ],
    };

void main() {
  group('parseOsrmRoute', () {
    test('đọc đúng quãng đường, thời gian, đổi [lng,lat] → LatLng', () {
      final r = parseOsrmRoute(_okBody());
      expect(r.distanceMeters, 2500);
      expect(r.durationSeconds, 420);
      expect(r.points.first, const LatLng(10.03, 105.78));
    });

    test('NoRoute → RouteException', () {
      expect(
        () => parseOsrmRoute({'code': 'NoRoute', 'routes': []}),
        throwsA(isA<RouteException>()),
      );
    });
  });

  group('OsrmRouteRepository', () {
    const a = LatLng(10.03, 105.78);
    const b = LatLng(10.00, 105.74);

    test('trả kết quả khi máy chủ OK', () async {
      final repo = OsrmRouteRepository(
        client:
            MockClient((_) async => http.Response(jsonEncode(_okBody()), 200)),
      );
      final r = await repo.getRoute(a, b);
      expect(r.points, hasLength(2));
    });

    test('lỗi HTTP → RouteException có thông báo dễ hiểu', () async {
      final repo = OsrmRouteRepository(
        client: MockClient((_) async => http.Response('busy', 503)),
      );
      expect(repo.getRoute(a, b), throwsA(isA<RouteException>()));
    });

    test('mất mạng → RouteException', () async {
      final repo = OsrmRouteRepository(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      expect(repo.getRoute(a, b), throwsA(isA<RouteException>()));
    });
  });
}
