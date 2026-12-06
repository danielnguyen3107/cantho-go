import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Kết quả tìm đường: các điểm để vẽ polyline + quãng đường, thời gian.
class RouteResult {
  const RouteResult(this.points, this.distanceMeters, this.durationSeconds);
  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
}

/// Lỗi chỉ đường có thông báo dành cho người dùng (không lộ chi tiết kỹ thuật).
class RouteException implements Exception {
  const RouteException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class RouteRepository {
  Future<RouteResult> getRoute(LatLng from, LatLng to);
}

/// Đọc JSON trả về của OSRM. Tách riêng để test được mà không cần mạng.
RouteResult parseOsrmRoute(Map<String, dynamic> body) {
  final routes = body['routes'] as List?;
  // OSRM trả 200 kèm code khác 'Ok' (vd: NoRoute) khi không tìm được tuyến.
  if (body['code'] != 'Ok' || routes == null || routes.isEmpty) {
    throw RouteException('Không tìm được tuyến đường (${body['code']})');
  }
  final route = routes.first as Map<String, dynamic>;
  final coords = route['geometry']['coordinates'] as List;
  return RouteResult(
    [
      for (final c in coords)
        LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
    ],
    (route['distance'] as num).toDouble(),
    (route['duration'] as num).toDouble(),
  );
}

/// Dùng server OSRM công khai, CHỈ để demo (giới hạn tải, không cam kết hoạt động).
/// Khi deploy: viết OpenRouteServiceRouteRepository và đổi trong provider.
class OsrmRouteRepository implements RouteRepository {
  OsrmRouteRepository({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<RouteResult> getRoute(LatLng from, LatLng to) async {
    final uri = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
      '?overview=full&geometries=geojson',
    );
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const RouteException('Không kết nối được máy chủ chỉ đường');
    }
    if (res.statusCode != 200) {
      throw RouteException('Máy chủ chỉ đường đang bận (${res.statusCode})');
    }
    return parseOsrmRoute(jsonDecode(res.body) as Map<String, dynamic>);
  }
}
