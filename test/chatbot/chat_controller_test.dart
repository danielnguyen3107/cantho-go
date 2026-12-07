import 'package:cantho_go/features/chatbot/data/chat_repository.dart';
import 'package:cantho_go/features/chatbot/domain/chat_message.dart';
import 'package:cantho_go/features/chatbot/presentation/chat_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repository giả: ghi lại lịch sử được gửi, trả lời hoặc ném lỗi theo ý test.
class _FakeRepo implements ChatRepository {
  _FakeRepo({this.fail = false});
  final bool fail;
  List<ChatMessage>? lastHistory;

  @override
  Future<ChatReply> ask(List<ChatMessage> history) async {
    lastHistory = history;
    if (fail) throw const ChatException('lỗi giả');
    return const ChatReply('trả lời', places: ['ben-ninh-kieu']);
  }
}

ProviderContainer _container(_FakeRepo repo) {
  final c = ProviderContainer(
    overrides: [chatRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('gửi câu hỏi → có câu hỏi và câu trả lời', () async {
    final c = _container(_FakeRepo());
    await c.read(chatControllerProvider.notifier).send('  Xin chào  ');
    final s = c.read(chatControllerProvider);
    expect(s.messages.map((m) => m.text), ['Xin chào', 'trả lời']);
    expect(s.messages.last.places, ['ben-ninh-kieu']);
    expect(s.sending, isFalse);
  });

  test('câu hỏi rỗng bị bỏ qua, quá dài thì báo lỗi', () async {
    final repo = _FakeRepo();
    final c = _container(repo);
    final ctrl = c.read(chatControllerProvider.notifier);
    await ctrl.send('   ');
    await ctrl.send('a' * (maxQuestionLength + 1));
    expect(repo.lastHistory, isNull);
    expect(c.read(chatControllerProvider).error, isNotNull);
  });

  test('lỗi từ server → giữ câu hỏi, hiện thông báo', () async {
    final c = _container(_FakeRepo(fail: true));
    await c.read(chatControllerProvider.notifier).send('Hỏi');
    final s = c.read(chatControllerProvider);
    expect(s.messages, hasLength(1));
    expect(s.error, 'lỗi giả');
  });

  test('chỉ gửi tối đa $maxHistoryMessages tin gần nhất', () {
    final all = [for (var i = 0; i < 20; i++) ChatMessage(ChatRole.user, '$i')];
    final recent = recentHistory(all);
    expect(recent, hasLength(maxHistoryMessages));
    expect(recent.last.text, '19');
  });
}
