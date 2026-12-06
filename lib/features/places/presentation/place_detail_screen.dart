import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/place.dart';
import 'place_image.dart';
import 'providers.dart';

class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(placeByIdProvider(placeId));

    return Scaffold(
      appBar: AppBar(),
      body: place.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (p) => p == null
            ? const Center(child: Text('Không tìm thấy địa điểm'))
            : _Body(place: p),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final children = ref.watch(childrenProvider(place.id));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: PlaceGallery(place: place, height: 220),
        ),
        const SizedBox(height: 16),
        Text(place.name, style: t.headlineSmall),
        const SizedBox(height: 12),
        Text(place.description),
        const SizedBox(height: 16),
        _info(Icons.place_outlined, 'Địa chỉ', place.address),
        _info(Icons.schedule, 'Giờ mở cửa', place.openHours),
        _info(Icons.confirmation_number_outlined, 'Giá vé', place.ticketPrice),
        _info(Icons.wb_twilight, 'Thời điểm nên đi', place.bestTime),
        _info(Icons.lightbulb_outline, 'Mẹo', place.tips),
        const SizedBox(height: 16),
        FilledButton.icon(
          icon: const Icon(Icons.map),
          label: const Text('Xem trên bản đồ'),
          onPressed: () {
            ref.read(selectedClusterProvider.notifier).state = place.id;
            context.go('/map');
          },
        ),
        const SizedBox(height: 24),
        children.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Lỗi: $e'),
          data: (list) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section(context, 'Ăn gì gần đây',
                  list.where((c) => c.type == PlaceType.food).toList()),
              _section(context, 'Check-in gần đây',
                  list.where((c) => c.type == PlaceType.checkin).toList()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _info(IconData icon, String label, String? value) {
    if (value == null) return const SizedBox.shrink();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }

  Widget _section(BuildContext context, String title, List<Place> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 210,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final c = items[i];
              return SizedBox(
                width: 220,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PlaceImage(place: c, height: 90),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              const Spacer(),
                              if (c.signatureDish != null)
                                Text('Món: ${c.signatureDish}'),
                              if (c.priceRange != null) Text(c.priceRange!),
                              if (c.bestTime != null)
                                Text('Nên đến: ${c.bestTime}'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
