import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/env.dart';
import '../../../core/theme.dart';
import '../../chatbot/domain/open_hours.dart';
import '../../places/domain/place.dart';
import '../../places/presentation/place_image.dart';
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
  bool _handlingPending = false;

  /// Điểm đang xem nhanh (thẻ ở đáy bản đồ).
  Place? _selected;

  /// Lọc loại điểm trên bản đồ; null = tất cả.
  PlaceType? _filter;

  /// Phóng đủ gần thì hiện tên cạnh marker; xa thì ẩn cho đỡ rối.
  static const _labelZoom = 14.5;
  bool _showLabels = false;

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

  /// Chọn một điểm: phóng tới đó, tô nổi marker, hiện thẻ xem nhanh ở đáy.
  void _select(Place p) {
    if (p.isMain) {
      ref.read(selectedClusterProvider.notifier).state = p.id;
    }
    setState(() => _selected = p);
    _map.move(p.location, math.max(_map.camera.zoom, 15.5));
  }

  void _showAll() {
    ref.read(selectedClusterProvider.notifier).state = null;
    _clearRoute();
    setState(() => _selected = null);
    _map.move(_canThoCenter, 13);
  }

  /// Các điểm hiện trên bản đồ theo bộ lọc. "Tất cả": điểm chính + quán và
  /// điểm check-in của cụm đang chọn (bản đồ không rối khi chưa chọn cụm).
  List<Place> _visible(List<Place> all, String? clusterId) {
    return switch (_filter) {
      null => [
          for (final p in all)
            if (p.isMain || (clusterId != null && p.parentId == clusterId)) p,
        ],
      final type => all.where((p) => p.type == type).toList(),
    };
  }

  Marker _marker(Place p) {
    final cs = Theme.of(context).colorScheme;
    final pal = context.palette;
    final selected = _selected?.id == p.id;
    final (bg, fg) = switch (p.type) {
      PlaceType.main => (cs.primary, cs.onPrimary),
      PlaceType.food => (pal.highlight, pal.onHighlight),
      PlaceType.checkin => (pal.water, Colors.white),
    };
    final base = p.isMain ? 40.0 : 32.0;
    final size = selected ? base + 10 : base;
    // Tên hiện khi phóng gần, hoặc luôn hiện với điểm đang chọn.
    final label = _showLabels || selected;
    const labelH = 22.0;
    final circle = GestureDetector(
      onTap: () => _select(p),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: Border.all(
              color: selected ? pal.cta : Colors.white,
              width: selected ? 3 : 2),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2)),
          ],
        ),
        child: Icon(_iconFor(p), color: fg, size: size * 0.5),
      ),
    );
    return Marker(
      point: p.location,
      width: label ? 150 : size,
      // Chừa khoảng trống phía trên bằng phía dưới để tâm vòng tròn
      // luôn nằm đúng tọa độ.
      height: label ? size + labelH * 2 + 4 : size,
      child: Semantics(
        button: true,
        label: p.name,
        child: !label
            ? circle
            : Column(
                children: [
                  const SizedBox(height: labelH + 2),
                  SizedBox(width: size, height: size, child: circle),
                  const SizedBox(height: 2),
                  GestureDetector(
                    onTap: () => _select(p),
                    child: Container(
                      height: labelH,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surface
                            .withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(AppRadius.tag),
                      ),
                      child: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              p.isMain ? FontWeight.w700 : FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allPlacesProvider).valueOrNull ?? const <Place>[];
    final mains = all.where((p) => p.isMain).toList();
    final clusterId = ref.watch(selectedClusterProvider);
    final cluster = mains.where((m) => m.id == clusterId).firstOrNull;
    final visible = _visible(all, clusterId);
    final cs = Theme.of(context).colorScheme;

    // Từ trang khác bấm "Chỉ đường"/"Xem trên bản đồ" → phóng vào cụm đó.
    ref.listen(selectedClusterProvider, (_, id) {
      final target = mains.where((m) => m.id == id).firstOrNull;
      if (target != null) _map.move(target.location, 16);
    });

    // Từ trang chi tiết bấm "Chỉ đường" → chọn điểm và tìm tuyến ngay
    // (chờ khung hình đầu vẽ xong để bản đồ sẵn sàng di chuyển camera).
    final pendingId = ref.watch(pendingRouteProvider);
    if (pendingId != null && all.isNotEmpty && !_handlingPending) {
      _handlingPending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handlingPending = false;
        if (!mounted) return;
        ref.read(pendingRouteProvider.notifier).state = null;
        final p = all.where((x) => x.id == pendingId).firstOrNull;
        if (p == null) return;
        setState(() => _selected = p);
        _directionsTo(p);
      });
    }

    final showRoute = _route != null && _routeTarget != null;
    final showCard = !showRoute && _selected != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(cluster?.name ?? 'Bản đồ'),
        actions: [
          if (clusterId != null || _selected != null)
            IconButton(
              tooltip: 'Xem toàn bộ',
              icon: const Icon(Icons.zoom_out_map),
              onPressed: _showAll,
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
            // Chạm vào chỗ trống → đóng thẻ xem nhanh.
            onTap: (_, __) {
              if (_selected != null) setState(() => _selected = null);
            },
            // Chỉ vẽ lại khi vượt ngưỡng hiện tên, không vẽ lại mỗi lần kéo.
            onPositionChanged: (camera, _) {
              final show = camera.zoom >= _labelZoom;
              if (show != _showLabels) setState(() => _showLabels = show);
            },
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
            if (cluster != null && _filter == null)
              CircleLayer(circles: [
                CircleMarker(
                  point: cluster.location,
                  radius: 700,
                  useRadiusInMeter: true,
                  color: cs.primary.withValues(alpha: 0.07),
                  borderColor: cs.primary.withValues(alpha: 0.6),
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
                    points: _route!.points,
                    strokeWidth: 5,
                    color: Colors.blue,
                    borderStrokeWidth: 2,
                    borderColor: Colors.white),
              ]),
            MarkerLayer(markers: [
              // Điểm chính vẽ sau để nằm trên; điểm đang chọn vẽ cuối cùng.
              for (final p in visible.where((p) => !p.isMain)) _marker(p),
              for (final p in visible.where((p) => p.isMain)) _marker(p),
              if (_selected != null &&
                  !visible.any((p) => p.id == _selected!.id))
                _marker(_selected!),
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
        Positioned(
          top: 8,
          left: 0,
          right: 0,
          child: _FilterChips(
            selected: _filter,
            counts: {
              for (final t in PlaceType.values)
                t: all.where((p) => p.type == t).length,
            },
            onSelected: (t) => setState(() {
              _filter = t;
              if (_selected != null && t != null && _selected!.type != t) {
                _selected = null;
              }
            }),
          ),
        ),
        if (_routing)
          const Positioned(
              top: 0, left: 0, right: 0, child: LinearProgressIndicator()),
        if (showRoute)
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
        if (showCard)
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: _PlaceQuickCard(
              key: ValueKey(_selected!.id),
              place: _selected!,
              routing: _routing,
              onClose: () => setState(() => _selected = null),
              onDirections: () => _directionsTo(_selected!),
              onDetails: () => context.push('/places/${_selected!.id}'),
            ),
          ),
      ]),
      // Có thẻ ở đáy → đẩy nút định vị lên trên thẻ.
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
            bottom: showCard
                ? 156
                : showRoute
                    ? 112
                    : 0),
        child: FloatingActionButton(
          tooltip: 'Vị trí của tôi',
          onPressed: _locateMe,
          child: const Icon(Icons.my_location),
        ),
      ),
    );
  }
}

/// Biểu tượng theo loại và danh mục: ghe cho sông nước, đình cho di tích…
IconData _iconFor(Place p) {
  final c = (p.category ?? '').toLowerCase();
  return switch (p.type) {
    PlaceType.food => Icons.ramen_dining,
    PlaceType.checkin => Icons.photo_camera,
    PlaceType.main when c.contains('sông') || c.contains('chợ') =>
      Icons.sailing,
    PlaceType.main when c.contains('lịch sử') || c.contains('văn hóa') =>
      Icons.account_balance,
    PlaceType.main => Icons.location_city,
  };
}

/// Chip lọc nổi trên bản đồ, cùng kiểu với tab Khám phá.
class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.selected,
    required this.counts,
    required this.onSelected,
  });

  final PlaceType? selected;
  final Map<PlaceType, int> counts;
  final ValueChanged<PlaceType?> onSelected;

  static const _options = <(PlaceType?, String, IconData)>[
    (null, 'Tất cả', Icons.layers_outlined),
    (PlaceType.main, 'Địa điểm', Icons.location_city),
    (PlaceType.food, 'Quán ăn', Icons.ramen_dining),
    (PlaceType.checkin, 'Check-in', Icons.photo_camera_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: _options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (type, label, icon) = _options[i];
          final on = selected == type;
          return ChoiceChip(
            avatar: Icon(icon,
                size: 16, color: on ? cs.onPrimary : cs.onSurfaceVariant),
            label: Text(type == null ? label : '$label (${counts[type] ?? 0})'),
            selected: on,
            showCheckmark: false,
            selectedColor: cs.primary,
            backgroundColor: cs.surface,
            labelStyle: TextStyle(color: on ? cs.onPrimary : cs.onSurface),
            elevation: 2,
            shadowColor: const Color(0x33000000),
            side: BorderSide(color: on ? cs.primary : cs.outlineVariant),
            onSelected: (_) => onSelected(type),
          );
        },
      ),
    );
  }
}

/// Thẻ xem nhanh ở đáy bản đồ khi chạm một marker: ảnh, tên, trạng thái mở
/// cửa, thông tin chính và hai nút Chỉ đường / Xem chi tiết.
class _PlaceQuickCard extends StatelessWidget {
  const _PlaceQuickCard({
    super.key,
    required this.place,
    required this.routing,
    required this.onClose,
    required this.onDirections,
    required this.onDetails,
  });

  final Place place;
  final bool routing;
  final VoidCallback onClose;
  final VoidCallback onDirections;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final pal = context.palette;
    final p = place;
    final open = isOpenAt(p.openHours, DateTime.now());
    final kind = switch (p.type) {
      PlaceType.main => p.category ?? 'Địa điểm',
      PlaceType.food => 'Quán ăn',
      PlaceType.checkin => 'Điểm chụp ảnh',
    };
    final info = switch (p.type) {
      PlaceType.food =>
        [p.signatureDish, p.priceRange].whereType<String>().join(', '),
      _ => p.bestTime != null ? 'Đẹp nhất ${p.bestTime}' : '',
    };

    return Material(
      color: cs.surface,
      elevation: 6,
      shadowColor: const Color(0x55000000),
      borderRadius: BorderRadius.circular(AppRadius.sheet),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(AppRadius.control),
              onTap: onDetails,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    child: SizedBox(
                        width: 76,
                        height: 76,
                        child: PlaceImage(place: p, height: 76)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Flexible(
                            child: Text(kind,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    t.labelMedium?.copyWith(color: cs.primary)),
                          ),
                          if (open != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: open
                                    ? pal.highlight
                                    : cs.surfaceContainerHighest,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.tag),
                              ),
                              child: Text(open ? 'Đang mở' : 'Đã đóng',
                                  style: t.labelSmall?.copyWith(
                                      color: open
                                          ? pal.onHighlight
                                          : cs.onSurfaceVariant)),
                            ),
                          ],
                        ]),
                        const SizedBox(height: 2),
                        Text(p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.titleMedium),
                        if (info.isNotEmpty)
                          Text(info,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall
                                  ?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    style: ctaButtonStyle(context),
                    onPressed: routing ? null : onDirections,
                    icon: routing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.directions),
                    label: const Text('Chỉ đường'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDetails,
                    child: const Text('Xem chi tiết'),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thẻ thông tin tuyến: giữ trên màn hình đến khi người dùng đóng.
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
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final km = (route.distanceMeters / 1000).toStringAsFixed(1);
    final min = (route.durationSeconds / 60).round();
    final water = context.palette.water;
    return Material(
      color: cs.surface,
      elevation: 6,
      shadowColor: const Color(0x55000000),
      borderRadius: BorderRadius.circular(AppRadius.sheet),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: water, width: 5)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: water.withValues(alpha: 0.15),
            child: Icon(Icons.directions, color: water),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Đến ${target.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: '$min',
                      style: t.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  TextSpan(text: ' phút   ', style: t.bodyMedium),
                  TextSpan(
                      text: km,
                      style:
                          t.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                  TextSpan(text: ' km', style: t.bodyMedium),
                ])),
                Text('Đường theo bản đồ, thời gian ước tính',
                    style: t.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Xóa tuyến',
            icon: const Icon(Icons.close),
            onPressed: onClose,
          ),
        ]),
      ),
    );
  }
}
