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

abstract class RouteRepository {
  Future<RouteResult> getRoute(LatLng from, LatLng to);
}

/// Dùng server OSRM công khai, CHỈ để demo.
/// Khi deploy: viết OpenRouteServiceRouteRepository và đổi trong provider.
class OsrmRouteRepository implements RouteRepository {
  @override
  Future<RouteResult> getRoute(LatLng from, LatLng to) async {
    final uri = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
      '?overview=full&geometries=geojson',
    );
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Không lấy được tuyến đường (${res.statusCode})');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    // OSRM trả 200 kèm code khác 'Ok' (vd: NoRoute) khi không tìm được tuyến.
    final routes = body['routes'] as List?;
    if (body['code'] != 'Ok' || routes == null || routes.isEmpty) {
      throw Exception('Không tìm được tuyến đường (${body['code']})');
    }
    final route = routes.first;
    final coords = route['geometry']['coordinates'] as List;
    return RouteResult(
      coords
          .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList(),
      (route['distance'] as num).toDouble(),
      (route['duration'] as num).toDouble(),
    );
  }
}
