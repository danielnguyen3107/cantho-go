import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/place.dart';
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
      appBar: AppBar(title: const Text('Khám phá')),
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
// Thẻ địa điểm chính
// ---------------------------------------------------------------------------
class _MainPlaceCard extends StatelessWidget {
  const _MainPlaceCard({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context) {
    final p = place;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go('/places/${p.id}'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (p.category != null)
                  Text(
                    p.category!,
                    style: t.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(p.name, style: t.titleLarge),
                const SizedBox(height: 4),
                Text(p.description,
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                if (p.bestTime != null) ...[
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.schedule, size: 16),
                    const SizedBox(width: 4),
                    Text('Nên đi: ${p.bestTime}'),
                  ]),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dòng quán ăn / điểm check-in
// ---------------------------------------------------------------------------
class _SubPlaceTile extends ConsumerWidget {
  const _SubPlaceTile({required this.place, this.parentName});
  final Place place;
  final String? parentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = place;
    final cs = Theme.of(context).colorScheme;
    final isFood = p.type == PlaceType.food;

    final line1 = isFood
        ? [p.signatureDish, p.priceRange].whereType<String>().join(' · ')
        : (p.bestTime != null ? 'Nên đến: ${p.bestTime}' : 'Điểm check-in');

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(32, 0, 16, 0),
      leading: CircleAvatar(
        backgroundColor: isFood ? cs.tertiaryContainer : cs.secondaryContainer,
        child: Icon(
          isFood ? Icons.restaurant : Icons.photo_camera_outlined,
          color: isFood ? cs.onTertiaryContainer : cs.onSecondaryContainer,
          size: 20,
        ),
      ),
      title: Text(p.name),
      subtitle: Text(
        [if (line1.isNotEmpty) line1, if (parentName != null) 'Gần $parentName']
            .join('\n'),
      ),
      isThreeLine: line1.isNotEmpty && parentName != null,
      trailing: const Icon(Icons.map_outlined),
      onTap: () {
        // Mở bản đồ, zoom vào cụm chứa điểm này
        ref.read(selectedClusterProvider.notifier).state = p.parentId;
        context.go('/map');
      },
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
            Icon(icon, size: 48),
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
