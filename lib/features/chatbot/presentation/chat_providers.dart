import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/env.dart';
import '../data/chat_repository.dart';
import '../domain/chat_message.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (Env.hasSupabase) return SupabaseChatRepository(Supabase.instance.client);
  return MockChatRepository();
});

class ChatState {
  const ChatState({this.messages = const [], this.sending = false, this.error});

  final List<ChatMessage> messages;
  final bool sending;
  final String? error;
}

/// Quản lý cuộc trò chuyện: gửi câu hỏi, nhận trả lời, xử lý lỗi.
class ChatController extends Notifier<ChatState> {
  @override
  ChatState build() => const ChatState();

  Future<void> send(String text) async {
    final q = text.trim();
    if (q.isEmpty || state.sending) return;
    if (q.length > maxQuestionLength) {
      state = ChatState(
        messages: state.messages,
        error: 'Câu hỏi tối đa $maxQuestionLength ký tự',
      );
      return;
    }

    final messages = [...state.messages, ChatMessage(ChatRole.user, q)];
    state = ChatState(messages: messages, sending: true);
    try {
      final reply =
          await ref.read(chatRepositoryProvider).ask(recentHistory(messages));
      state = ChatState(
        messages: [
          ...messages,
          ChatMessage(
            ChatRole.assistant,
            reply.text,
            places: reply.places,
            itinerary: reply.itinerary,
          ),
        ],
      );
    } on ChatException catch (e) {
      state = ChatState(messages: messages, error: e.message);
    }
  }

  void clear() => state = const ChatState();
}

final chatControllerProvider =
    NotifierProvider<ChatController, ChatState>(ChatController.new);
