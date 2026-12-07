import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/chat_message.dart';
import 'chat_providers.dart';
import 'place_cards.dart';

/// Câu hỏi gợi ý khi chưa có tin nhắn nào.
const _suggestions = [
  'Chợ nổi Cái Răng nên đi lúc mấy giờ?',
  'Gần Bến Ninh Kiều có quán gì ngon?',
  'Vé vào Nhà cổ Bình Thủy bao nhiêu?',
];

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trợ lý du lịch'),
        actions: [
          if (state.messages.isNotEmpty)
            IconButton(
              tooltip: 'Cuộc trò chuyện mới',
              icon: const Icon(Icons.refresh),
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
                    padding: const EdgeInsets.all(12),
                    itemCount: state.messages.length + (state.sending ? 1 : 0),
                    itemBuilder: (_, i) => i < state.messages.length
                        ? _MessageItem(message: state.messages[i])
                        : const _Typing(),
                  ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Trợ lý chỉ trả lời dựa trên dữ liệu của app và có thể sai, '
              'hãy kiểm tra lại giờ mở cửa, giá vé.',
              style: TextStyle(fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      enabled: !state.sending,
                      maxLength: maxQuestionLength,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Hỏi về địa điểm, quán ăn…',
                        border: OutlineInputBorder(),
                        isDense: true,
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    tooltip: 'Gửi',
                    icon: const Icon(Icons.send),
                    onPressed: state.sending ? null : _send,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onPick});
  final void Function(String) onPick;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.chat_bubble_outline, size: 48),
        const SizedBox(height: 12),
        Text('Xin chào! Mình là hướng dẫn viên ảo của CầnThơ Go.',
            style: t.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        const Text(
            'Hỏi mình về Bến Ninh Kiều, Chợ nổi Cái Răng, Đình Bình Thủy '
            'và các quán ăn quanh đó.',
            textAlign: TextAlign.center),
        const SizedBox(height: 20),
        for (final s in _suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ActionChip(label: Text(s), onPressed: () => onPick(s)),
          ),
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
    if (message.isUser || message.places.isEmpty) {
      return _Bubble(message: message);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Bubble(message: message),
        ChatPlaceCards(slugs: message.places, reply: message.text),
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
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 340),
        decoration: BoxDecoration(
          color: user ? cs.primary : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: SelectableText(
          message.text,
          style: TextStyle(color: user ? cs.onPrimary : cs.onSurface),
        ),
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) => const Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.all(12),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
}
