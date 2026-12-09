import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/env.dart';
import '../../../core/theme.dart';
import '../../places/domain/time_ranges.dart';
import '../data/saved_itinerary_repository.dart';
import '../domain/itinerary.dart';
import 'itinerary_providers.dart';

final _tileUrl = Env.hasCartoKey
    ? 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png?key=${Env.cartoKey}'
    : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// Màn kết quả: bản đồ các chặng (đánh số) + dòng thời gian.
/// Bỏ một điểm → đổi yêu cầu → provider tính lại lịch ngay trên máy.
class ItineraryResultScreen extends ConsumerWidget {
  const ItineraryResultScreen({super.key});

  void _exclude(WidgetRef ref, String placeId) {
    final req = ref.read(currentRequestProvider);
    if (req == null) return;
    ref.read(currentRequestProvider.notifier).state =
        req.copyWith(excluded: {...req.excluded, placeId});
  }

  void _restore(WidgetRef ref) {
    final req = ref.read(currentRequestProvider);
    if (req == null) return;
    ref.read(currentRequestProvider.notifier).state =
        req.copyWith(excluded: const {});
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final req = ref.read(currentRequestProvider);
    if (req == null) return;
    final savedId = ref.read(currentSavedIdProvider);
    final existing = (ref.read(savedItinerariesProvider).valueOrNull ?? [])
        .where((s) => s.id == savedId)
        .firstOrNull;
    final controller =
        TextEditingController(text: existing?.title ?? defaultTitle(req));

    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lưu lịch trình'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Tên lịch'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Lưu')),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.trim().isEmpty) return;

    final id = savedId ?? DateTime.now().microsecondsSinceEpoch.toString();
    await ref.read(savedItinerariesProvider.notifier).save(SavedItinerary(
          id: id,
          title: title.trim(),
          createdAt: existing?.createdAt ?? DateTime.now(),
          request: req,
        ));
    ref.read(currentSavedIdProvider.notifier).state = id;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã lưu "${title.trim()}" trên máy')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(itineraryProvider);
    final req = ref.watch(currentRequestProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch trình của bạn'),
        actions: [
          IconButton(
            tooltip: 'Lưu lịch',
            icon: const Icon(Icons.bookmark_add_outlined),
            onPressed: req == null ? null : () => _save(context, ref),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Không tải được địa điểm: $e')),
        data: (it) {
          if (it == null) {
            return const Center(child: Text('Chưa có lịch. Quay lại để tạo.'));
          }
          return _ResultBody(
            itinerary: it,
            onExclude: (id) => _exclude(ref, id),
            onRestore: () => _restore(ref),
          );
        },
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  const _ResultBody({
    required this.itinerary,
    required this.onExclude,
    required this.onRestore,
  });

  final Itinerary itinerary;
  final void Function(String placeId) onExclude;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final req = itinerary.request;
    final placeStops = itinerary.placeStops;
    final totalKm =
        itinerary.stops.fold<double>(0, (sum, s) => sum + s.distanceKm);

    var n = 0;
    final numbers = <Stop, int>{
      for (final s in itinerary.stops)
        if (s.place != null) s: ++n,
    };

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (placeStops.isNotEmpty)
          SizedBox(height: 220, child: _RouteMap(stops: placeStops)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoPill(
                  icon: Icons.schedule,
                  text: '${formatMinutes(req.startMinute)}–'
                      '${formatMinutes(req.endMinute)}'),
              _InfoPill(
                  icon: Icons.place_outlined,
                  text: '${placeStops.length} điểm'),
              _InfoPill(
                  icon: Icons.route,
                  text: '${totalKm.toStringAsFixed(1)} km, '
                      '${req.transport.label.toLowerCase()}'),
            ],
          ),
        ),
        for (final w in itinerary.warnings)
          Card(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            color: context.palette.highlight.withValues(alpha: 0.25),
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(w, style: text.bodyMedium),
            ),
          ),
        if (req.excluded.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onRestore,
                icon: const Icon(Icons.undo),
                label: Text('Khôi phục ${req.excluded.length} điểm đã bỏ'),
              ),
            ),
          ),
        if (itinerary.stops.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Không xếp được điểm nào trong khung giờ này. '
                'Thử đổi giờ bắt đầu hoặc chọn 1 ngày.'),
          ),
        const SizedBox(height: 8),
        for (final s in itinerary.stops)
          _StopTile(
            stop: s,
            number: numbers[s],
            onExclude: s.place == null ? null : () => onExclude(s.place!.id),
          ),
      ],
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: cs.primary),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.labelLarge),
      ]),
    );
  }
}

/// Một chặng trên dòng thời gian: cột giờ, đường ray nối các chặng (màu nước
/// phù sa) với huy hiệu số, và thẻ nội dung bên phải.
class _StopTile extends StatelessWidget {
  const _StopTile({required this.stop, this.number, this.onExclude});

  final Stop stop;
  final int? number;
  final VoidCallback? onExclude;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final place = stop.place;
    final free = stop.kind == StopKind.free;
    final muted = text.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final rail = context.palette.water.withValues(alpha: 0.5);

    final content = free
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text('${stop.reason}, đến ${formatMinutes(stop.end)}',
                style: muted?.copyWith(fontStyle: FontStyle.italic)),
          )
        : Container(
            decoration: BoxDecoration(
              color: stop.kind == StopKind.meal
                  ? context.palette.highlight.withValues(alpha: 0.14)
                  : cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.card),
              onTap: () => context.push('/places/${place.id}'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (stop.kind == StopKind.meal)
                            Text('Ăn uống',
                                style: text.labelSmall
                                    ?.copyWith(color: cs.onSurfaceVariant)),
                          Text(place!.name, style: text.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                              '${formatMinutes(stop.start)}–'
                              '${formatMinutes(stop.end)}. ${stop.reason}',
                              style: muted),
                        ],
                      ),
                    ),
                    if (onExclude != null)
                      IconButton(
                        tooltip: 'Bỏ điểm này',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: onExclude,
                      ),
                  ],
                ),
              ),
            ),
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 48,
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(formatMinutes(stop.start),
                    style: text.labelLarge?.copyWith(
                        color: free ? cs.onSurfaceVariant : cs.onSurface,
                        fontWeight: FontWeight.w600)),
              ),
            ),
            SizedBox(
              width: 36,
              child: Column(children: [
                Container(width: 2, height: 12, color: rail),
                _Badge(stop: stop, number: number),
                Expanded(child: Container(width: 2, color: rail)),
              ]),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (stop.travelMinutes > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                            'Di chuyển ${stop.travelMinutes} phút, '
                            '${stop.distanceKm.toStringAsFixed(1)} km',
                            style: muted),
                      ),
                    content,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.stop, this.number});
  final Stop stop;
  final int? number;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.palette;
    if (number == null) {
      return SizedBox(
        width: 28,
        height: 28,
        child: Icon(Icons.local_cafe_outlined,
            size: 18, color: cs.onSurfaceVariant),
      );
    }
    final meal = stop.kind == StopKind.meal;
    return CircleAvatar(
      radius: 14,
      backgroundColor: meal ? palette.highlight : cs.primary,
      foregroundColor: meal ? palette.onHighlight : cs.onPrimary,
      child: Text('$number',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
    );
  }
}

/// Bản đồ nhỏ: marker đánh số theo thứ tự + đường nối thẳng (ước lượng,
/// không gọi dịch vụ chỉ đường để màn này chạy được cả khi offline).
class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.stops});
  final List<Stop> stops;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.palette;
    final points = [for (final s in stops) s.place!.location];
    final fit = points.length == 1
        ? CameraFit.coordinates(
            coordinates: [
              points.first,
              LatLng(points.first.latitude + 0.005,
                  points.first.longitude + 0.005),
            ],
            padding: const EdgeInsets.all(40),
          )
        : CameraFit.coordinates(
            coordinates: points, padding: const EdgeInsets.all(32));

    return FlutterMap(
      options: MapOptions(
        initialCameraFit: fit,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.pinchZoom |
              InteractiveFlag.drag |
              InteractiveFlag.doubleTapZoom,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: _tileUrl,
          retinaMode: Env.hasCartoKey && RetinaMode.isHighDensity(context),
          maxZoom: 20,
          userAgentPackageName: 'vn.cantho.cantho_go',
          tileProvider: CancellableNetworkTileProvider(),
        ),
        PolylineLayer(polylines: [
          Polyline(
            points: points,
            strokeWidth: 3,
            color: palette.water,
            pattern: StrokePattern.dashed(segments: const [8, 6]),
          ),
        ]),
        MarkerLayer(markers: [
          for (var i = 0; i < stops.length; i++)
            Marker(
              point: points[i],
              width: 28,
              height: 28,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stops[i].kind == StopKind.meal
                      ? palette.highlight
                      : cs.primary,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: stops[i].kind == StopKind.meal
                        ? palette.onHighlight
                        : cs.onPrimary,
                  ),
                ),
              ),
            ),
        ]),
      ],
    );
  }
}
