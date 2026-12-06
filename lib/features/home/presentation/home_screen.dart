import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../places/domain/place.dart';
import '../../places/presentation/providers.dart';
import '../domain/suggestion.dart';

/// Tất cả quán ăn thuộc các cụm (gom từ điểm phụ của từng địa điểm chính).
final foodPlacesProvider = FutureProvider<List<Place>>((ref) async {
  final mains = await ref.watch(mainPlacesProvider.future);
  final repo = ref.watch(placeRepositoryProvider);
  final lists = await Future.wait(mains.map((m) => repo.getChildren(m.id)));
  return lists.expand((l) => l).where((p) => p.type == PlaceType.food).toList();
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mains = ref.watch(mainPlacesProvider);

    return Scaffold(
      body: mains.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorView(
          message: '$e',
          onRetry: () => ref.invalidate(mainPlacesProvider),
        ),
        data: (places) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(mainPlacesProvider);
            ref.invalidate(foodPlacesProvider);
            await ref.read(mainPlacesProvider.future);
          },
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Hero(places: places)),
              const SliverToBoxAdapter(child: _QuickActions()),
              const _SectionTitle('Địa điểm nổi bật'),
              SliverToBoxAdapter(child: _FeaturedPlaces(places: places)),
              const _SectionTitle('Ăn gì ở Cần Thơ'),
              const _FoodList(),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Đầu trang: lời chào + gợi ý theo giờ
// ---------------------------------------------------------------------------
class _Hero extends StatelessWidget {
  const _Hero({required this.places});
  final List<Place> places;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final suggestion = suggestFor(places, now);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cs.primary, cs.tertiary],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greetingFor(now),
                style: TextStyle(color: cs.onPrimary.withValues(alpha: 0.85)),
              ),
              const SizedBox(height: 4),
              Text(
                'Khám phá Cần Thơ',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: cs.onPrimary, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Sông nước, chợ nổi và ẩm thực miền Tây',
                style: TextStyle(color: cs.onPrimary.withValues(alpha: 0.85)),
              ),
              if (suggestion != null) ...[
                const SizedBox(height: 20),
                _SuggestionCard(suggestion: suggestion),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.suggestion});
  final NowSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = suggestion.place;

    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go('/places/${p.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: cs.primaryContainer,
                child: Icon(
                  suggestion.isNow ? Icons.wb_sunny_outlined : Icons.schedule,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestion.isNow ? 'Đẹp nhất lúc này' : 'Sắp tới giờ đẹp',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: cs.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(p.name,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('Nên đi: ${suggestion.window}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Lối tắt
// ---------------------------------------------------------------------------
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  void _comingSoon(BuildContext context, String name) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$name: sắp ra mắt')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Row(
        children: [
          _ActionTile(
            icon: Icons.map_outlined,
            label: 'Bản đồ',
            onTap: () => context.go('/map'),
          ),
          _ActionTile(
            icon: Icons.explore_outlined,
            label: 'Khám phá',
            onTap: () => context.go('/places'),
          ),
          _ActionTile(
            icon: Icons.route_outlined,
            label: 'Lịch trình',
            onTap: () => _comingSoon(context, 'Lịch trình'),
          ),
          _ActionTile(
            icon: Icons.chat_bubble_outline,
            label: 'Trợ lý AI',
            onTap: () => _comingSoon(context, 'Trợ lý AI'),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: cs.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: cs.onSecondaryContainer),
              ),
              const SizedBox(height: 6),
              Text(label, style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Địa điểm nổi bật (thẻ trượt ngang)
// ---------------------------------------------------------------------------
class _FeaturedPlaces extends StatelessWidget {
  const _FeaturedPlaces({required this.places});
  final List<Place> places;

  IconData _iconFor(Place p) => switch (p.id) {
        'cho-noi-cai-rang' => Icons.sailing_outlined,
        'dinh-binh-thuy' => Icons.temple_buddhist_outlined,
        _ => Icons.location_city_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 184,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: places.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final p = places[i];
          return SizedBox(
            width: 220,
            child: Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.go('/places/${p.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Chỗ dành cho ảnh (task "Ảnh địa điểm" sẽ thay bằng ảnh thật).
                    // Expanded: ảnh chiếm phần còn lại sau khi chữ đủ chỗ,
                    // nên không bị tràn khi người dùng bật cỡ chữ lớn.
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        color: cs.primaryContainer,
                        child: Icon(_iconFor(p),
                            size: 36, color: cs.onPrimaryContainer),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.category ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: cs.primary),
                          ),
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (p.bestTime != null)
                            Text('Nên đi: ${p.bestTime}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall),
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
    );
  }
}

// ---------------------------------------------------------------------------
// Quán ăn
// ---------------------------------------------------------------------------
class _FoodList extends ConsumerWidget {
  const _FoodList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(foodPlacesProvider);
    final cs = Theme.of(context).colorScheme;

    return foods.when(
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: LinearProgressIndicator(),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child:
            Padding(padding: const EdgeInsets.all(16), child: Text('Lỗi: $e')),
      ),
      data: (list) => SliverList.builder(
        itemCount: list.length,
        itemBuilder: (context, i) {
          final f = list[i];
          final subtitle =
              [f.signatureDish, f.priceRange].whereType<String>().join(' · ');
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: cs.tertiaryContainer,
              child: Icon(Icons.restaurant, color: cs.onTertiaryContainer),
            ),
            title: Text(f.name),
            subtitle: subtitle.isEmpty ? null : Text(subtitle),
            trailing: const Icon(Icons.map_outlined),
            onTap: () {
              // Mở bản đồ, zoom vào cụm chứa quán này
              ref.read(selectedClusterProvider.notifier).state = f.parentId;
              context.go('/map');
            },
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Text(text, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text('Không tải được dữ liệu',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center, maxLines: 3),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}
