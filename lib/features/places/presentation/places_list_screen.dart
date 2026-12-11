import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../chatbot/domain/open_hours.dart';
import '../domain/place.dart';
import 'place_image.dart';
import 'providers.dart';

/// Tab Khám phá: tìm kiếm + lọc theo loại trên toàn bộ địa điểm, quán ăn, check-in.
class PlacesListScreen extends ConsumerStatefulWidget {
  const PlacesListScreen({super.key});

  @override
  ConsumerState<PlacesListScreen> createState() => _PlacesListScreenState();
}

class _PlacesListScreenState extends ConsumerState<PlacesListScreen> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    // Giữ lại từ khóa cũ khi quay lại tab
    _search = TextEditingController(text: ref.read(placeQueryProvider));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(String value) =>
      ref.read(placeQueryProvider.notifier).state = value;

  void _clear() {
    _search.clear();
    _setQuery('');
    ref.read(placeTypeFilterProvider.notifier).state = null;
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(filteredPlacesProvider);
    final query = ref.watch(placeQueryProvider);
    final all = ref.watch(allPlacesProvider).valueOrNull ?? const <Place>[];
    final parentNames = {
      for (final p in all.where((p) => p.isMain)) p.id: p.name,
    };

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Khám phá'),
            Text('Địa điểm, quán ăn và góc chụp ảnh ở Cần Thơ',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchBar(
              controller: _search,
              hintText: 'Tìm địa điểm, quán ăn, món...',
              leading: const Icon(Icons.search),
              trailing: [
                if (query.isNotEmpty)
                  IconButton(
                    tooltip: 'Xóa',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _search.clear();
                      _setQuery('');
                    },
                  ),
              ],
              onChanged: _setQuery,
              elevation: const WidgetStatePropertyAll(0),
            ),
          ),
          const _TypeChips(),
          const Divider(height: 1),
          Expanded(
            child: results.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _Message(
                icon: Icons.cloud_off,
                title: 'Không tải được dữ liệu',
                detail: '$e',
                action: FilledButton(
                  onPressed: () => ref.invalidate(allPlacesProvider),
                  child: const Text('Thử lại'),
                ),
              ),
              data: (list) => list.isEmpty
                  ? _Message(
                      icon: Icons.search_off,
                      title: 'Không tìm thấy kết quả',
                      detail: 'Thử từ khóa khác, hoặc bỏ bộ lọc.',
                      action: OutlinedButton(
                        onPressed: _clear,
                        child: const Text('Xóa tìm kiếm và bộ lọc'),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(allPlacesProvider);
                        await ref.read(allPlacesProvider.future);
                      },
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: list.length,
                        itemBuilder: (context, i) {
                          final p = list[i];
                          return p.isMain
                              ? _MainPlaceCard(place: p)
                              : _SubPlaceTile(
                                  place: p,
                                  parentName: parentNames[p.parentId],
                                );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Chip lọc theo loại, kèm số kết quả
// ---------------------------------------------------------------------------
class _TypeChips extends ConsumerWidget {
  const _TypeChips();

  static const _options = <(PlaceType?, String, IconData)>[
    (null, 'Tất cả', Icons.apps),
    (PlaceType.main, 'Địa điểm', Icons.location_on_outlined),
    (PlaceType.food, 'Quán ăn', Icons.restaurant),
    (PlaceType.checkin, 'Check-in', Icons.photo_camera_outlined),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(placeTypeFilterProvider);
    final counts = ref.watch(typeCountsProvider);
    final total = counts.values.fold(0, (a, b) => a + b);

    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (type, label, icon) = _options[i];
          final count = type == null ? total : counts[type] ?? 0;
          return Center(
            child: ChoiceChip(
              avatar: Icon(icon, size: 18),
              label: Text('$label ($count)'),
              selected: selected == type,
              showCheckmark: false,
              onSelected: (_) =>
                  ref.read(placeTypeFilterProvider.notifier).state = type,
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Thẻ địa điểm chính: ảnh bìa lớn, nhãn loại trên ảnh, tên kiểu biển hiệu
// ---------------------------------------------------------------------------
class _MainPlaceCard extends StatelessWidget {
  const _MainPlaceCard({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context) {
    final p = place;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final pal = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/places/${p.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  PlaceImage(place: p, height: 160),
                  if (p.category != null)
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: pal.highlight,
                          borderRadius: BorderRadius.circular(AppRadius.tag),
                        ),
                        child: Text(p.category!,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: pal.onHighlight)),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: signageStyle(context, size: 24)),
                    const SizedBox(height: 4),
                    Text(p.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            t.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                    if (p.bestTime != null) ...[
                      const SizedBox(height: 10),
                      Row(children: [
                        Icon(Icons.wb_twilight, size: 16, color: cs.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text('Đẹp nhất ${p.bestTime}',
                              style: t.labelLarge?.copyWith(color: cs.primary)),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dòng quán ăn / điểm check-in: ảnh nhỏ, thông tin chính, nút xem bản đồ
// ---------------------------------------------------------------------------
class _SubPlaceTile extends ConsumerWidget {
  const _SubPlaceTile({required this.place, this.parentName});
  final Place place;
  final String? parentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = place;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final isFood = p.type == PlaceType.food;
    final open = isOpenAt(p.openHours, DateTime.now());

    final line1 = isFood
        ? [p.signatureDish, p.priceRange].whereType<String>().join(', ')
        : (p.bestTime != null ? 'Đẹp nhất ${p.bestTime}' : 'Điểm chụp ảnh');

    return InkWell(
      onTap: () => context.push('/places/${p.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.control),
              child: SizedBox(
                  width: 64,
                  height: 64,
                  child: PlaceImage(place: p, height: 64)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(
                        isFood ? Icons.restaurant : Icons.photo_camera_outlined,
                        size: 14,
                        color: cs.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall),
                    ),
                  ]),
                  if (line1.isNotEmpty)
                    Text(line1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall),
                  Text(
                    [
                      if (open != null) open ? 'Đang mở' : 'Đã đóng',
                      if (parentName != null) 'gần $parentName',
                    ].join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(
                        color: open == true ? cs.primary : cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Xem trên bản đồ',
              icon: const Icon(Icons.map_outlined),
              onPressed: () {
                ref.read(selectedClusterProvider.notifier).state = p.parentId;
                context.go('/map');
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.detail,
    required this.action,
  });
  final IconData icon;
  final String title;
  final String detail;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(detail, textAlign: TextAlign.center, maxLines: 3),
            const SizedBox(height: 16),
            action,
          ],
        ),
      ),
    );
  }
}
