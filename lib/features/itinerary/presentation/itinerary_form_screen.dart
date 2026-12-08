import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../places/domain/time_ranges.dart';
import '../domain/itinerary.dart';
import 'itinerary_providers.dart';

/// Màn tạo lịch trình: chọn thời lượng, sở thích, phương tiện, giờ bắt đầu.
/// Bên dưới là danh sách lịch đã lưu trên máy.
class ItineraryFormScreen extends ConsumerStatefulWidget {
  const ItineraryFormScreen({super.key});

  @override
  ConsumerState<ItineraryFormScreen> createState() =>
      _ItineraryFormScreenState();
}

class _ItineraryFormScreenState extends ConsumerState<ItineraryFormScreen> {
  TripLength _length = TripLength.fullDay;
  final Set<Interest> _interests = {};
  Transport _transport = Transport.motorbike;
  int _start = ItineraryRequest.suggestedStart(const {});

  /// Người dùng đã tự chỉnh giờ → không ghi đè bằng giờ gợi ý nữa.
  bool _startEdited = false;

  void _toggleInterest(Interest i) {
    setState(() {
      _interests.contains(i) ? _interests.remove(i) : _interests.add(i);
      if (!_startEdited) _start = ItineraryRequest.suggestedStart(_interests);
    });
  }

  Future<void> _pickStart() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _start ~/ 60, minute: _start % 60),
      helpText: 'Giờ bắt đầu',
    );
    if (picked == null) return;
    setState(() {
      _start = picked.hour * 60 + picked.minute;
      _startEdited = true;
    });
  }

  void _create() {
    ref.read(currentSavedIdProvider.notifier).state = null;
    ref.read(currentRequestProvider.notifier).state = ItineraryRequest(
      length: _length,
      interests: {..._interests},
      startMinute: _start,
      transport: _transport,
    );
    context.push('/itinerary/plan');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final early = _start < 6 * 60;

    return Scaffold(
      appBar: AppBar(title: const Text('Lịch trình')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text('Bạn có bao lâu ở Cần Thơ?', style: text.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<TripLength>(
            segments: const [
              ButtonSegment(value: TripLength.halfDay, label: Text('Nửa ngày')),
              ButtonSegment(value: TripLength.fullDay, label: Text('1 ngày')),
            ],
            selected: {_length},
            onSelectionChanged: (s) => setState(() => _length = s.first),
          ),
          const SizedBox(height: 24),
          Text('Bạn thích gì?', style: text.titleMedium),
          const SizedBox(height: 4),
          Text('Không chọn = đi đủ các điểm chính.',
              style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in Interest.values)
                FilterChip(
                  label: Text(i.label),
                  selected: _interests.contains(i),
                  onSelected: (_) => _toggleInterest(i),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Đi bằng gì?', style: text.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<Transport>(
            segments: [
              for (final t in Transport.values)
                ButtonSegment(value: t, label: Text(t.label)),
            ],
            selected: {_transport},
            onSelectionChanged: (s) => setState(() => _transport = s.first),
          ),
          const SizedBox(height: 24),
          Text('Bắt đầu lúc', style: text.titleMedium),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickStart,
            icon: const Icon(Icons.schedule),
            label: Text(formatMinutes(_start)),
          ),
          if (early && !_startEdited)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Gợi ý dậy sớm để kịp chợ nổi Cái Răng họp lúc rạng sáng.',
                style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          const SizedBox(height: 28),
          FilledButton.icon(
            style: ctaButtonStyle(context),
            onPressed: _create,
            icon: const Icon(Icons.route),
            label: const Text('Tạo lịch trình'),
          ),
          const SizedBox(height: 32),
          const _SavedList(),
        ],
      ),
    );
  }
}

class _SavedList extends ConsumerWidget {
  const _SavedList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedItinerariesProvider);
    final text = Theme.of(context).textTheme;
    final items = saved.valueOrNull ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Lịch đã lưu', style: text.titleMedium),
        const SizedBox(height: 4),
        for (final s in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.bookmark_outline),
            title: Text(s.title),
            subtitle: Text(
              'Bắt đầu ${formatMinutes(s.request.startMinute)}, '
              '${s.request.transport.label.toLowerCase()}',
            ),
            trailing: IconButton(
              tooltip: 'Xóa',
              icon: const Icon(Icons.delete_outline),
              onPressed: () =>
                  ref.read(savedItinerariesProvider.notifier).delete(s.id),
            ),
            onTap: () {
              ref.read(currentSavedIdProvider.notifier).state = s.id;
              ref.read(currentRequestProvider.notifier).state = s.request;
              context.push('/itinerary/plan');
            },
          ),
      ],
    );
  }
}
