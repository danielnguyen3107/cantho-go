import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/env.dart';
import '../../places/domain/place.dart';
import '../../places/presentation/providers.dart';
import '../data/route_repository.dart';

final routeRepositoryProvider =
    Provider<RouteRepository>((ref) => OsrmRouteRepository());

/// Vị trí giả lập khi demo (Bến Ninh Kiều) — dùng khi GPS lỗi hoặc ở xa Cần Thơ.
const _demoLocation = LatLng(10.0300, 105.7800);
const _canThoCenter = LatLng(10.0400, 105.7700);

/// Nguồn ô bản đồ (xem Env.cartoKey).
final _tileUrl = Env.hasCartoKey
    ? 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png?key=${Env.cartoKey}'
    : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _map = MapController();
  LatLng? _me;
  RouteResult? _route;
  Place? _routeTarget;
  bool _routing = false;
  bool _useDemoLocation = false;

  /// Lấy vị trí hiện tại. GPS không dùng được → vị trí demo và BÁO cho người dùng
  /// (trước đây lặng lẽ dùng vị trí demo nên tuyến vẽ sai mà không ai biết).
  Future<LatLng> _getMyLocation() async {
    if (_useDemoLocation) return _demoLocation;
    String? reason;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        reason = 'Dịch vụ vị trí đang tắt';
      } else {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.denied ||
            perm == LocationPermission.deniedForever) {
          reason = 'Chưa cấp quyền vị trí';
        } else {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings:
                const LocationSettings(accuracy: LocationAccuracy.high),
          );
          return LatLng(pos.latitude, pos.longitude);
        }
      }
    } catch (_) {
      reason = 'Không lấy được vị trí';
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$reason — dùng vị trí demo (Bến Ninh Kiều)'),
      ));
    }
    return _demoLocation;
  }

  Future<void> _locateMe() async {
    final me = await _getMyLocation();
    if (!mounted) return;
    setState(() => _me = me);
    _map.move(me, 15);
  }

  Future<void> _directionsTo(Place p) async {
    if (_routing) return; // chặn bấm liên tục gửi nhiều yêu cầu
    setState(() => _routing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // Luôn lấy vị trí mới: người dùng có thể đã di chuyển hoặc đổi chế độ demo.
      final me = await _getMyLocation();
      final r =
          await ref.read(routeRepositoryProvider).getRoute(me, p.location);
      if (!mounted) return;
      setState(() {
        _me = me;
        _route = r;
        _routeTarget = p;
      });
      _map.fitCamera(CameraFit.coordinates(
        coordinates: [me, ...r.points],
        padding: const EdgeInsets.fromLTRB(48, 48, 48, 160),
      ));
    } catch (e) {
      final msg =
          e is RouteException ? e.message : 'Lỗi chỉ đường, thử lại sau';
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  void _clearRoute() => setState(() {
        _route = null;
        _routeTarget = null;
      });

  void _showPopup(Place p) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(p.description, maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            if (p.address != null) Text('Địa chỉ: ${p.address}'),
            if (p.signatureDish != null)
              Text('Món nổi bật: ${p.signatureDish}'),
            if (p.priceRange != null) Text('Giá: ${p.priceRange}'),
            if (p.openHours != null) Text('Mở cửa: ${p.openHours}'),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.directions),
                  label: const Text('Chỉ đường'),
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    _directionsTo(p);
                  },
                ),
              ),
              if (p.isMain) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    child: const Text('Xem chi tiết'),
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      context.go('/places/${p.id}');
                    },
                  ),
                ),
              ],
            ]),
          ],
        ),
      ),
    );
  }

  void _selectCluster(Place main) {
    ref.read(selectedClusterProvider.notifier).state = main.id;
    _map.move(main.location, 16);
    _showPopup(main);
  }

  Marker _marker(Place p, {required bool main}) {
    final color = switch (p.type) {
      PlaceType.main => Colors.red,
      PlaceType.food => Colors.orange,
      PlaceType.checkin => Colors.purple,
    };
    final icon = switch (p.type) {
      PlaceType.main => Icons.location_on,
      PlaceType.food => Icons.restaurant,
      PlaceType.checkin => Icons.photo_camera,
    };
    return Marker(
      point: p.location,
      width: main ? 44 : 34,
      height: main ? 44 : 34,
      child: GestureDetector(
        onTap: () => main ? _selectCluster(p) : _showPopup(p),
        child: main
            ? Icon(icon, color: color, size: 44)
            : CircleAvatar(
                backgroundColor: color,
                child: Icon(icon, color: Colors.white, size: 18),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mains = ref.watch(mainPlacesProvider).valueOrNull ?? [];
    final clusterId = ref.watch(selectedClusterProvider);
    final children = clusterId == null
        ? <Place>[]
        : ref.watch(childrenProvider(clusterId)).valueOrNull ?? [];
    final cluster = mains.where((m) => m.id == clusterId).firstOrNull;

    // Từ trang chi tiết bấm "Xem trên bản đồ" → zoom vào cụm đó.
    ref.listen(selectedClusterProvider, (_, id) {
      final target = mains.where((m) => m.id == id).firstOrNull;
      if (target != null) _map.move(target.location, 16);
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(cluster?.name ?? 'Bản đồ'),
        actions: [
          if (clusterId != null)
            IconButton(
              tooltip: 'Xem toàn bộ',
              icon: const Icon(Icons.zoom_out_map),
              onPressed: () {
                ref.read(selectedClusterProvider.notifier).state = null;
                _clearRoute();
                _map.move(_canThoCenter, 13);
              },
            ),
          PopupMenuButton<bool>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) => setState(() {
              _useDemoLocation = v;
              _me = null; // vị trí cũ không còn đúng chế độ mới
              _route = null;
              _routeTarget = null;
            }),
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: !_useDemoLocation,
                checked: _useDemoLocation,
                child: const Text('Giả lập vị trí (demo)'),
              ),
            ],
          ),
        ],
      ),
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: cluster?.location ?? _canThoCenter,
            initialZoom: cluster == null ? 13 : 16,
          ),
          children: [
            TileLayer(
              // Có CARTO_KEY → nền CARTO Voyager (đẹp, chạy tốt trên web).
              // Không có → tile.openstreetmap.org (ổn trên điện thoại, hay bị chặn trên web).
              urlTemplate: _tileUrl,
              retinaMode: Env.hasCartoKey && RetinaMode.isHighDensity(context),
              maxZoom: 20,
              userAgentPackageName: 'vn.cantho.cantho_go',
              // Hủy tải các ô bản đồ đã trượt khỏi màn hình (mượt hơn trên web)
              tileProvider: CancellableNetworkTileProvider(),
              // In lỗi ra terminal nếu ô bản đồ không tải được (dễ chẩn đoán)
              errorTileCallback: (tile, error, stackTrace) => debugPrint(
                  '[Map] Không tải được ô ${tile.coordinates}: $error'),
            ),
            if (cluster != null)
              CircleLayer(circles: [
                CircleMarker(
                  point: cluster.location,
                  radius: 700,
                  useRadiusInMeter: true,
                  color: Colors.teal.withValues(alpha: 0.08),
                  borderColor: Colors.teal,
                  borderStrokeWidth: 1,
                ),
              ]),
            if (_route != null)
              PolylineLayer(polylines: [
                // Đoạn nét đứt: từ vị trí thật tới điểm bắt đầu trên đường
                // (OSRM "bắt dính" điểm xuất phát vào con đường gần nhất).
                if (_me != null)
                  Polyline(
                    points: [_me!, _route!.points.first],
                    strokeWidth: 3,
                    color: Colors.blue,
                    pattern: const StrokePattern.dotted(),
                  ),
                Polyline(
                    points: _route!.points, strokeWidth: 5, color: Colors.blue),
              ]),
            MarkerLayer(markers: [
              ...children.map((c) => _marker(c, main: false)),
              ...mains.map((m) => _marker(m, main: true)),
              if (_me != null)
                Marker(
                  point: _me!,
                  width: 22,
                  height: 22,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                  ),
                ),
            ]),
            const RichAttributionWidget(attributions: [
              TextSourceAttribution('© OpenStreetMap contributors'),
              TextSourceAttribution('© CARTO'),
            ]),
          ],
        ),
        if (_routing) const LinearProgressIndicator(),
        if (_route != null && _routeTarget != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: _RouteCard(
              target: _routeTarget!,
              route: _route!,
              onClose: _clearRoute,
            ),
          ),
      ]),
      // Có thẻ tuyến → đẩy nút lên trên thẻ (không che nút trên AppBar).
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: _route != null ? 72 : 0),
        child: FloatingActionButton(
          tooltip: 'Vị trí của tôi',
          onPressed: _locateMe,
          child: const Icon(Icons.my_location),
        ),
      ),
    );
  }
}

/// Thẻ thông tin tuyến: giữ trên màn hình đến khi người dùng đóng
/// (trước đây chỉ hiện SnackBar vài giây rồi mất).
class _RouteCard extends StatelessWidget {
  const _RouteCard({
    required this.target,
    required this.route,
    required this.onClose,
  });

  final Place target;
  final RouteResult route;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final km = (route.distanceMeters / 1000).toStringAsFixed(1);
    final min = (route.durationSeconds / 60).round();
    return Card(
      elevation: 4,
      child: ListTile(
        leading: const Icon(Icons.directions_car),
        title: Text(target.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('$km km · khoảng $min phút', style: t.bodyMedium),
        trailing: IconButton(
          tooltip: 'Xóa tuyến',
          icon: const Icon(Icons.close),
          onPressed: onClose,
        ),
      ),
    );
  }
}
