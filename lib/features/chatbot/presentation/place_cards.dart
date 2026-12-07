import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../places/domain/place.dart';
import '../../places/presentation/place_image.dart';
import '../../places/presentation/providers.dart';
import '../domain/open_hours.dart';
import '../domain/place_mentions.dart';

/// Hàng thẻ địa điểm bấm được, hiện dưới câu trả lời của trợ lý.
/// Chỉ hiện địa điểm vừa được công cụ tra ra VÀ có tên trong câu trả lời.
class ChatPlaceCards extends ConsumerWidget {
  const ChatPlaceCards({super.key, required this.slugs, required this.reply});

  final List<String> slugs;
  final String reply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (slugs.isEmpty) return const SizedBox.shrink();
    final all = ref.watch(allPlacesProvider).valueOrNull;
    if (all == null) return const SizedBox.shrink();

    final candidates = all.where((p) => slugs.contains(p.id)).toList();
    final places = placesMentioned(reply, candidates);
    if (places.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 172,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        itemCount: places.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => _PlaceCard(place: places[i]),
      ),
    );
  }
}

class _PlaceCard extends ConsumerWidget {
  const _PlaceCard({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final open = isOpenAt(place.openHours, DateTime.now());

    return SizedBox(
      width: 168,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go('/places/${place.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PlaceImage(place: place, height: 78),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 4, 0),
                child: Text(place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 10, right: 2),
                child: Row(
                  children: [
                    if (open != null) ...[
                      Icon(Icons.circle,
                          size: 8,
                          color: open ? context.palette.highlight : cs.outline),
                      const SizedBox(width: 4),
                      Text(open ? 'Đang mở' : 'Đang đóng', style: t.bodySmall),
                    ],
                    const Spacer(),
                    IconButton(
                      tooltip: 'Xem trên bản đồ',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.map_outlined, size: 20),
                      onPressed: () {
                        ref.read(selectedClusterProvider.notifier).state =
                            place.parentId ?? place.id;
                        context.go('/map');
                      },
                    ),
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
