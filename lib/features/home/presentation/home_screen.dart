import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../places/domain/place.dart';
import '../../places/presentation/place_image.dart';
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
            onTap: () => context.push('/chat'),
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
/// Băng chuyền địa điểm nổi bật: tự lướt sang phải mỗi vài giây, hết thì vòng
/// về đầu; người dùng vẫn vuốt tay được. Số địa điểm bao nhiêu cũng dùng được.
class _FeaturedPlaces extends StatefulWidget {
  const _FeaturedPlaces({required this.places});
  final List<Place> places;

  @override
  State<_FeaturedPlaces> createState() => _FeaturedPlacesState();
}

class _FeaturedPlacesState extends State<_FeaturedPlaces> {
  static const _interval = Duration(seconds: 4);

  // 0.86: thẻ kế tiếp ló ra một chút ở mép phải → người dùng biết vuốt được,
  // nhưng thẻ đang xem luôn hiện trọn (không bị "cắt khung").
  final _controller = PageController(viewportFraction: 0.86);
  Timer? _timer;
  int _page = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restartTimer();
  }

  @override
  void didUpdateWidget(covariant _FeaturedPlaces old) {
    super.didUpdateWidget(old);
    if (old.places.length != widget.places.length) _restartTimer();
  }

  /// Tự lướt chỉ khi có từ 2 thẻ trở lên và người dùng KHÔNG bật
  /// "giảm chuyển động" trong cài đặt máy.
  void _restartTimer() {
    _timer?.cancel();
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (widget.places.length < 2 || reduceMotion) return;
    _timer = Timer.periodic(_interval, (_) => _next());
  }

  void _next() {
    if (!_controller.hasClients) return;
    final last = widget.places.length - 1;
    if (_page >= last) {
      _controller.animateToPage(0,
          duration: const Duration(milliseconds: 700), curve: Curves.easeInOut);
    } else {
      _controller.nextPage(
          duration: const Duration(milliseconds: 450), curve: Curves.easeOut);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final places = widget.places;
    if (places.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        SizedBox(
          height: 230,
          // Người dùng chạm/vuốt → dừng tự lướt; thả tay → đếm lại từ đầu,
          // để băng chuyền không giật đi ngay khi họ đang xem.
          child: Listener(
            onPointerDown: (_) => _timer?.cancel(),
            onPointerUp: (_) => _restartTimer(),
            onPointerCancel: (_) => _restartTimer(),
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              itemCount: places.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => Padding(
                padding: EdgeInsets.only(
                  left: i == 0 ? 16 : 6,
                  right: i == places.length - 1 ? 16 : 6,
                ),
                child: _FeaturedCard(place: places[i], large: true),
              ),
            ),
          ),
        ),
        if (places.length > 1) ...[
          const SizedBox(height: 10),
          // Chấm vị trí: cho biết còn bao nhiêu thẻ và đang ở thẻ nào.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < places.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page ? cs.primary : cs.outlineVariant,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.place, this.large = false});
  final Place place;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/places/${place.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh bìa; chưa có ảnh/tải lỗi → ô màu theo loại điểm.
            // Expanded: ảnh chiếm phần còn lại sau khi chữ đủ chỗ,
            // nên không bị tràn khi người dùng bật cỡ chữ lớn.
            Expanded(child: PlaceImage(place: place)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (large && place.category != null)
                    Text(
                      place.category!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.labelSmall?.copyWith(color: cs.primary),
                    ),
                  Text(
                    place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: large ? t.titleMedium : t.titleSmall,
                  ),
                  if (place.bestTime != null)
                    Text(
                      'Nên đi: ${place.bestTime}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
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
    final t = Theme.of(context).textTheme;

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
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            // Ảnh món đặc trưng của quán (chưa có ảnh → ô màu kèm biểu tượng).
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.tag),
              child:
                  SizedBox.square(dimension: 52, child: PlaceImage(place: f)),
            ),
            title: Text(f.name, style: t.titleSmall),
            subtitle: subtitle.isEmpty
                ? null
                : Text(subtitle,
                    style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            // Bấm vào quán → trang chi tiết quán.
            onTap: () => context.go('/places/${f.id}'),
            // Nút riêng để mở bản đồ, zoom vào cụm chứa quán này.
            trailing: IconButton(
              tooltip: 'Xem trên bản đồ',
              icon: const Icon(Icons.map_outlined),
              onPressed: () {
                ref.read(selectedClusterProvider.notifier).state = f.parentId;
                context.go('/map');
              },
            ),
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
