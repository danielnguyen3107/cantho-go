import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../itinerary/presentation/itinerary_chat_card.dart';
import '../domain/chat_message.dart';
import 'chat_providers.dart';
import 'place_cards.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final q = text ?? _input.text;
    _input.clear();
    ref.read(chatControllerProvider.notifier).send(q);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatControllerProvider);
    ref.listen(chatControllerProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length) _scrollToEnd();
      if (next.error != null && next.error != prev?.error) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.error!)));
      }
    });

    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          const _AssistantAvatar(size: 36),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Trợ lý du lịch'),
              Text(
                state.sending
                    ? 'Đang soạn trả lời…'
                    : 'Địa điểm, quán ăn, lịch trình',
                style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ]),
        actions: [
          if (state.messages.isNotEmpty)
            IconButton(
              tooltip: 'Cuộc trò chuyện mới',
              icon: const Icon(Icons.add_comment_outlined),
              onPressed: ref.read(chatControllerProvider.notifier).clear,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: state.messages.isEmpty
                ? _Welcome(onPick: _send)
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                    itemCount: state.messages.length + (state.sending ? 1 : 0),
                    itemBuilder: (_, i) => i < state.messages.length
                        ? _MessageItem(message: state.messages[i])
                        : const _Typing(),
                  ),
          ),
          _Composer(
            controller: _input,
            sending: state.sending,
            onSend: () => _send(),
          ),
        ],
      ),
    );
  }
}

/// Ô soạn tin dạng viên thuốc, nút gửi tròn; dòng nhắc kiểm tra thông tin ở trên.
class _Composer extends StatelessWidget {
  const _Composer(
      {required this.controller, required this.sending, required this.onSend});
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Material(
      color: cs.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Trợ lý trả lời theo dữ liệu của app và có thể sai. '
                'Hãy kiểm tra lại giờ mở cửa, giá vé.',
                textAlign: TextAlign.center,
                style: t.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      enabled: !sending,
                      maxLength: maxQuestionLength,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      decoration: InputDecoration(
                        hintText: 'Hỏi về địa điểm, quán ăn, lịch trình…',
                        filled: true,
                        fillColor: cs.surfaceContainerHigh,
                        counterText: '',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Gửi',
                    style: IconButton.styleFrom(
                      backgroundColor: cs.primary,
                      foregroundColor: cs.onPrimary,
                      minimumSize: const Size(46, 46),
                    ),
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: sending ? null : onSend,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hình đại diện của trợ lý: chiếc ghe trên nền lá dừa.
class _AssistantAvatar extends StatelessWidget {
  const _AssistantAvatar({this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: cs.primary,
      child: Icon(Icons.sailing, size: size * 0.55, color: cs.onPrimary),
    );
  }
}

/// Màn chào: khối giới thiệu như đầu trang chủ + các nhóm câu hỏi gợi ý.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.onPick});
  final void Function(String) onPick;

  static const _groups = <(IconData, String, List<String>)>[
    (
      Icons.wb_twilight,
      'Đi đâu, lúc nào',
      [
        'Chợ nổi Cái Răng nên đi lúc mấy giờ?',
        'Vé vào Nhà cổ Bình Thủy bao nhiêu?',
      ]
    ),
    (
      Icons.restaurant,
      'Ăn gì',
      [
        'Gần Bến Ninh Kiều có quán gì ngon?',
      ]
    ),
    (
      Icons.route,
      'Lên lịch',
      [
        'Lên lịch 1 ngày ở Cần Thơ cho mình',
        'Nửa buổi sáng, thích chợ nổi, đi ô tô',
      ]
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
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
              Text('Chào bạn!',
                  style: signageStyle(context, size: 30, color: cs.onPrimary)),
              const SizedBox(height: 6),
              Text(
                'Mình là hướng dẫn viên ảo của CầnThơ Go. Hỏi mình về chợ nổi, '
                'Bến Ninh Kiều, Đình Bình Thủy, quán ăn quanh đó, hoặc nhờ '
                'mình lên lịch đi chơi.',
                style: t.bodyMedium?.copyWith(
                    color: cs.onPrimary.withValues(alpha: 0.9), height: 1.45),
              ),
            ],
          ),
        ),
        for (final (icon, title, questions) in _groups) ...[
          const SizedBox(height: 20),
          Row(children: [
            Icon(icon, size: 18, color: cs.primary),
            const SizedBox(width: 8),
            Text(title, style: t.titleSmall),
          ]),
          const SizedBox(height: 8),
          for (final q in questions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: cs.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  side: BorderSide(color: cs.outlineVariant),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  onTap: () => onPick(q),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    child: Row(children: [
                      Expanded(child: Text(q, style: t.bodyMedium)),
                      Icon(Icons.north_east,
                          size: 16, color: cs.onSurfaceVariant),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// Một tin nhắn: bong bóng chữ + (với trợ lý) hàng thẻ địa điểm bên dưới.
class _MessageItem extends StatelessWidget {
  const _MessageItem({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final itinerary = message.itinerary;
    if (message.isUser || (message.places.isEmpty && itinerary == null)) {
      return _Bubble(message: message);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Bubble(message: message),
        // Có lịch trình thì hiện thẻ lịch (đã gồm các điểm), không hiện thêm thẻ địa điểm.
        Padding(
          padding: const EdgeInsets.only(left: 36),
          child: itinerary != null
              ? ItineraryChatCard(request: itinerary)
              : ChatPlaceCards(slugs: message.places, reply: message.text),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final user = message.isUser;
    const r = Radius.circular(18);
    const tail = Radius.circular(4);
    final bubble = Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      constraints: const BoxConstraints(maxWidth: 320),
      decoration: BoxDecoration(
        color: user ? cs.primary : cs.surfaceContainerLow,
        border: user ? null : Border.all(color: cs.outlineVariant),
        // Góc nhọn phía người nói, như đuôi bong bóng.
        borderRadius: BorderRadius.only(
          topLeft: r,
          topRight: r,
          bottomLeft: user ? r : tail,
          bottomRight: user ? tail : r,
        ),
      ),
      child: SelectableText(
        message.text,
        style:
            TextStyle(color: user ? cs.onPrimary : cs.onSurface, height: 1.45),
      ),
    );
    if (user) {
      return Align(alignment: Alignment.centerRight, child: bubble);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 6, right: 8),
          child: _AssistantAvatar(),
        ),
        Flexible(child: bubble),
      ],
    );
  }
}

/// Ba chấm nhấp nháy trong bong bóng khi trợ lý đang trả lời.
class _Typing extends StatefulWidget {
  const _Typing();

  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Độ đậm chấm thứ [i]: lần lượt sáng lên rồi mờ đi.
  double _dot(int i) {
    final phase = (_c.value * 3 - i) % 3; // 0..3
    final lit = phase < 1 ? 1 - phase : 0.0;
    return 0.25 + 0.65 * lit;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final still = MediaQuery.of(context).disableAnimations;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 6, right: 8),
          child: _AssistantAvatar(),
        ),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            border: Border.all(color: cs.outlineVariant),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomRight: Radius.circular(18),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    width: 7,
                    height: 7,
                    margin: EdgeInsets.only(left: i == 0 ? 0 : 5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cs.onSurfaceVariant
                          .withValues(alpha: still ? 0.6 : _dot(i)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
