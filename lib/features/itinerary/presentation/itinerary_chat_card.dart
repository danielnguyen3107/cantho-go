import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../places/domain/time_ranges.dart';
import '../../places/presentation/providers.dart';
import '../domain/itinerary.dart';
import 'itinerary_providers.dart';

/// Thẻ lịch trình trong khung chat (generative UI).
/// Trợ lý chỉ gửi THAM SỐ; thẻ chạy cùng bộ xếp lịch với màn Lịch trình,
/// nên lịch trong chat và lịch mở ra luôn giống hệt nhau.
class ItineraryChatCard extends ConsumerWidget {
  const ItineraryChatCard({super.key, required this.request});
  final ItineraryRequest request;

  static const _preview = 4;

  void _open(BuildContext context, WidgetRef ref) {
    ref.read(currentSavedIdProvider.notifier).state = null;
    ref.read(currentRequestProvider.notifier).state = request;
    context.push('/itinerary/plan');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(allPlacesProvider).valueOrNull;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    if (all == null) return const SizedBox.shrink();

    final it = buildItinerary(request, all);
    final stops = it.placeStops;
    final title =
        '${request.length == TripLength.halfDay ? 'Nửa ngày' : '1 ngày'}, '
        '${formatMinutes(request.startMinute)}–${formatMinutes(request.endMinute)}, '
        '${request.transport.label.toLowerCase()}';

    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 40),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _open(context, ref),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.route, size: 20, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(title, style: text.titleSmall)),
                ]),
                const SizedBox(height: 8),
                if (stops.isEmpty)
                  Text('Không xếp được điểm nào trong khung giờ này.',
                      style: text.bodySmall)
                else
                  for (final s in stops.take(_preview))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(children: [
                        SizedBox(
                          width: 46,
                          child: Text(formatMinutes(s.start),
                              style: text.bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                        ),
                        Icon(
                          s.kind == StopKind.meal
                              ? Icons.restaurant
                              : Icons.place_outlined,
                          size: 16,
                          color: s.kind == StopKind.meal
                              ? context.palette.water
                              : cs.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(s.place!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium),
                        ),
                      ]),
                    ),
                if (stops.length > _preview)
                  Padding(
                    padding: const EdgeInsets.only(left: 46, top: 2),
                    child: Text('và ${stops.length - _preview} điểm nữa',
                        style: text.bodySmall
                            ?.copyWith(color: cs.onSurfaceVariant)),
                  ),
                if (it.warnings.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(it.warnings.first,
                        style: text.bodySmall
                            ?.copyWith(color: cs.onSurfaceVariant)),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _open(context, ref),
                    child: const Text('Xem lịch và bản đồ'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
