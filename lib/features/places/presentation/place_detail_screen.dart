import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../chatbot/domain/open_hours.dart';
import '../domain/place.dart';
import 'place_image.dart';
import 'providers.dart';

/// Trang chi tiết: ảnh lớn tràn đầu trang, tên địa điểm viết kiểu biển hiệu,
/// thông tin nhanh gom một khối, mẹo của dân địa phương, quán và điểm gần đó.
class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(placeByIdProvider(placeId));

    return Scaffold(
      body: place.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Scaffold(
          appBar: AppBar(),
          body: Center(child: Text('Không tải được địa điểm: $e')),
        ),
        data: (p) => p == null
            ? Scaffold(
                appBar: AppBar(),
                body: const Center(child: Text('Không tìm thấy địa điểm')),
              )
            : _Body(place: p),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.place});
  final Place place;

  void _showOnMap(BuildContext context, WidgetRef ref) {
    ref.read(selectedClusterProvider.notifier).state =
        place.parentId ?? place.id;
    // Nút này là "Chỉ đường": bản đồ mở ra sẽ tự tìm và vẽ tuyến tới điểm này.
    ref.read(pendingRouteProvider.notifier).state = place.id;
    context.go('/map');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final children = place.isMain
        ? ref.watch(childrenProvider(place.id))
        : const AsyncValue<List<Place>>.data([]);
    final parent = place.parentId == null
        ? null
        : ref.watch(placeByIdProvider(place.parentId!)).valueOrNull;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 320,
          backgroundColor: cs.surface,
          foregroundColor: cs.onSurface,
          leading: const _RoundBack(),
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.parallax,
            background: Stack(
              fit: StackFit.expand,
              children: [
                PlaceGallery(place: place, height: 360),
                // Nền tối dần ở đáy để tên địa điểm luôn đọc được trên ảnh.
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.45, 1],
                        colors: [Colors.transparent, Color(0xCC13201B)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 20,
                  child: IgnorePointer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _TypeTag(place: place),
                        const SizedBox(height: 8),
                        Text(
                          place.name,
                          style: signageStyle(context,
                              size: 32, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          sliver: SliverList.list(children: [
            if (parent != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.tag),
                  onTap: () => context.push('/places/${parent.id}'),
                  child: Text('Thuộc khu ${parent.name}',
                      style: t.labelLarge?.copyWith(color: cs.primary)),
                ),
              ),
            Text(place.description, style: t.bodyLarge?.copyWith(height: 1.5)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  style: ctaButtonStyle(context),
                  onPressed: () => _showOnMap(context, ref),
                  icon: const Icon(Icons.directions),
                  label: const Text('Chỉ đường'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/chat'),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Hỏi trợ lý'),
                ),
              ),
            ]),
            const SizedBox(height: 24),
            _FactsCard(place: place),
            if (place.tips != null) ...[
              const SizedBox(height: 16),
              _TipCallout(text: place.tips!),
            ],
            children.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 24),
                child: LinearProgressIndicator(),
              ),
              error: (e, _) => const SizedBox.shrink(),
              data: (list) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _NearbySection(
                    title: 'Ăn gì gần đây',
                    items: list.where((c) => c.type == PlaceType.food).toList(),
                  ),
                  _NearbySection(
                    title: 'Chụp ảnh gần đây',
                    items:
                        list.where((c) => c.type == PlaceType.checkin).toList(),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

/// Nút quay lại tròn, nổi rõ trên ảnh sáng lẫn ảnh tối.
class _RoundBack extends StatelessWidget {
  const _RoundBack();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Material(
        color: cs.surface.withValues(alpha: 0.9),
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: 'Quay lại',
          icon: Icon(Icons.arrow_back, color: cs.onSurface, size: 20),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/places'),
        ),
      ),
    );
  }
}

class _TypeTag extends StatelessWidget {
  const _TypeTag({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final label = switch (place.type) {
      PlaceType.main => place.category ?? 'Địa điểm',
      PlaceType.food => 'Quán ăn',
      PlaceType.checkin => 'Điểm chụp ảnh',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: p.highlight,
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      child: Text(label,
          style: TextStyle(
              color: p.onHighlight, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// Thông tin nhanh gom một khối, mỗi dòng một biểu tượng; giờ mở cửa kèm
/// trạng thái "Đang mở / Đã đóng" tính tại chỗ.
class _FactsCard extends StatelessWidget {
  const _FactsCard({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final open = isOpenAt(place.openHours, DateTime.now());
    final rows = <Widget>[
      if (place.signatureDish != null)
        _Fact(Icons.ramen_dining_outlined, 'Món nên thử', place.signatureDish!),
      if (place.priceRange != null)
        _Fact(Icons.payments_outlined, 'Giá', place.priceRange!),
      if (place.openHours != null)
        _Fact(Icons.schedule, 'Giờ mở cửa', place.openHours!,
            badge: open == null ? null : _OpenBadge(open: open)),
      if (place.bestTime != null)
        _Fact(Icons.wb_twilight, 'Nên đến lúc', place.bestTime!),
      if (place.ticketPrice != null)
        _Fact(Icons.confirmation_number_outlined, 'Giá vé', place.ticketPrice!),
      if (place.visitMinutes != null)
        _Fact(Icons.hourglass_bottom, 'Dành khoảng',
            '${place.visitMinutes} phút'),
      if (place.address != null)
        _Fact(Icons.place_outlined, 'Địa chỉ', place.address!),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: cs.outlineVariant),
      ),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 52, color: cs.outlineVariant),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label, this.value, {this.badge});
  final IconData icon;
  final String label;
  final String value;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: cs.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: t.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(value, style: t.bodyMedium),
              ],
            ),
          ),
          if (badge != null) ...[const SizedBox(width: 8), badge!],
        ],
      ),
    );
  }
}

class _OpenBadge extends StatelessWidget {
  const _OpenBadge({required this.open});
  final bool open;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: open ? p.highlight : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      child: Text(open ? 'Đang mở' : 'Đã đóng',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: open ? p.onHighlight : cs.onSurfaceVariant,
          )),
    );
  }
}

/// Mẹo: vạch màu phù sa bên trái, như ghi chú của người địa phương.
class _TipCallout extends StatelessWidget {
  const _TipCallout({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final water = context.palette.water;
    return Container(
      decoration: BoxDecoration(
        color: water.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border(left: BorderSide(color: water, width: 4)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.lightbulb_outline, size: 18, color: water),
            const SizedBox(width: 6),
            Text('Mẹo của dân địa phương',
                style: t.labelLarge?.copyWith(color: water)),
          ]),
          const SizedBox(height: 6),
          Text(text, style: t.bodyMedium?.copyWith(height: 1.45)),
        ],
      ),
    );
  }
}

class _NearbySection extends StatelessWidget {
  const _NearbySection({required this.title, required this.items});
  final String title;
  final List<Place> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleLarge),
          const SizedBox(height: 12),
          SizedBox(
            height: 206,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final c = items[i];
                final open = isOpenAt(c.openHours, DateTime.now());
                final line = c.type == PlaceType.food
                    ? c.signatureDish ?? c.priceRange
                    : c.bestTime != null
                        ? 'Đẹp nhất ${c.bestTime}'
                        : null;
                return SizedBox(
                  width: 200,
                  child: Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.push('/places/${c.id}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PlaceImage(place: c, height: 110),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.titleSmall),
                                const SizedBox(height: 2),
                                if (line != null)
                                  Text(line,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.bodySmall?.copyWith(
                                          color: cs.onSurfaceVariant)),
                                if (open == true)
                                  Text('Đang mở',
                                      style: t.labelSmall
                                          ?.copyWith(color: cs.primary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
