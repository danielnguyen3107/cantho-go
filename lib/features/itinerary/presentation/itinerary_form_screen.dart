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

  static IconData _interestIcon(Interest i) => switch (i) {
        Interest.river => Icons.sailing,
        Interest.history => Icons.account_balance_outlined,
        Interest.food => Icons.ramen_dining_outlined,
        Interest.checkin => Icons.photo_camera_outlined,
      };

  static IconData _transportIcon(Transport t) => switch (t) {
        Transport.motorbike => Icons.two_wheeler,
        Transport.car => Icons.directions_car_outlined,
        Transport.walk => Icons.directions_walk,
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final early = _start < 6 * 60;

    return Scaffold(
      appBar: AppBar(title: const Text('Lịch trình')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [cs.primary, cs.tertiary],
              ),
              borderRadius: BorderRadius.circular(AppRadius.image),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Một ngày ở Cần Thơ',
                    style:
                        signageStyle(context, size: 28, color: cs.onPrimary)),
                const SizedBox(height: 6),
                Text(
                  'Chọn vài điều bạn thích, app xếp giờ từng điểm theo giờ mở '
                  'cửa, lúc đẹp nhất và bữa ăn gần đó.',
                  style: text.bodyMedium?.copyWith(
                      color: cs.onPrimary.withValues(alpha: 0.9), height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'Bạn có bao lâu?',
            child: SegmentedButton<TripLength>(
              segments: const [
                ButtonSegment(
                    value: TripLength.halfDay,
                    icon: Icon(Icons.wb_sunny_outlined),
                    label: Text('Nửa ngày')),
                ButtonSegment(
                    value: TripLength.fullDay,
                    icon: Icon(Icons.brightness_6_outlined),
                    label: Text('1 ngày')),
              ],
              selected: {_length},
              onSelectionChanged: (s) => setState(() => _length = s.first),
            ),
          ),
          _Section(
            title: 'Bạn thích gì?',
            hint: 'Không chọn thì đi đủ các điểm chính.',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in Interest.values)
                  FilterChip(
                    avatar: Icon(_interestIcon(i), size: 18),
                    label: Text(i.label),
                    selected: _interests.contains(i),
                    showCheckmark: false,
                    onSelected: (_) => _toggleInterest(i),
                  ),
              ],
            ),
          ),
          _Section(
            title: 'Đi bằng gì?',
            child: SegmentedButton<Transport>(
              segments: [
                for (final t in Transport.values)
                  ButtonSegment(
                      value: t,
                      icon: Icon(_transportIcon(t)),
                      label: Text(t.label)),
              ],
              selected: {_transport},
              onSelectionChanged: (s) => setState(() => _transport = s.first),
            ),
          ),
          _Section(
            title: 'Bắt đầu lúc',
            hint: early && !_startEdited
                ? 'Gợi ý dậy sớm để kịp chợ nổi họp lúc rạng sáng.'
                : null,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.control),
              onTap: _pickStart,
              child: Ink(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Row(children: [
                  Text(formatMinutes(_start),
                      style: text.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text('Đổi giờ', style: text.labelLarge),
                  const SizedBox(width: 4),
                  const Icon(Icons.schedule, size: 18),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: ctaButtonStyle(context),
              onPressed: _create,
              icon: const Icon(Icons.route),
              label: const Text('Xếp lịch cho tôi'),
            ),
          ),
          const SizedBox(height: 28),
          const _SavedList(),
        ],
      ),
    );
  }
}

/// Một nhóm lựa chọn trong khối nền nhạt, có tiêu đề và dòng gợi ý.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.hint});
  final String title;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleSmall),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(hint!,
                style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          ],
          const SizedBox(height: 10),
          child,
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
        const SizedBox(height: 4),
        for (final s in items)
          Card(
            margin: const EdgeInsets.only(top: 8),
            child: ListTile(
              leading: Icon(Icons.bookmark,
                  color: Theme.of(context).colorScheme.primary),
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
          ),
      ],
    );
  }
}
