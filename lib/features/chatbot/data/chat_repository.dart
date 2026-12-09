import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../itinerary/data/itinerary_proposal.dart';
import '../../itinerary/domain/itinerary.dart';
import '../domain/chat_message.dart';

/// Hợp đồng gọi trợ lý AI. Giao diện không biết phía sau là Gemini hay Mock.
/// Bỏ ký hiệu Markdown đơn giản (**đậm**, *nghiêng*, # tiêu đề) mà mô hình
/// đôi khi vẫn trả về, vì màn hình chat hiển thị văn bản thường.
String stripMarkdown(String text) => text
    .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m[1]!)
    .replaceAllMapped(
        RegExp(r'(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])'), (m) => m[1]!)
    .replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '')
    .replaceAll(RegExp(r'^\*\s+', multiLine: true), '- ')
    .trim();

abstract class ChatRepository {
  /// [history] gồm cả câu hỏi mới nhất ở cuối.
  Future<ChatReply> ask(List<ChatMessage> history);
}

class ChatException implements Exception {
  const ChatException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Gọi Supabase Edge Function `chat` (key Gemini nằm ở server, không ở app).
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<ChatReply> ask(List<ChatMessage> history) async {
    try {
      final res = await _db.functions.invoke(
        'chat',
        body: {'messages': history.map((m) => m.toJson()).toList()},
      ).timeout(const Duration(seconds: 60));
      final data = res.data as Map?;
      final reply = data?['reply'];
      if (reply is String && reply.trim().isNotEmpty) {
        final places = data?['places'];
        return ChatReply(
          stripMarkdown(reply),
          places:
              places is List ? places.whereType<String>().toList() : const [],
          itinerary: parseItineraryProposal(data?['itinerary']),
        );
      }
      throw const ChatException('Trợ lý chưa trả lời được, thử lại nhé');
    } on FunctionException catch (e) {
      final details = e.details;
      final msg = details is Map ? details['error'] : null;
      throw ChatException(
        msg is String ? msg : 'Trợ lý đang bận (${e.status}), thử lại sau',
      );
    } on ChatException {
      rethrow;
    } on TimeoutException {
      throw const ChatException('Trợ lý phản hồi quá lâu, thử lại nhé');
    } catch (_) {
      throw const ChatException('Không kết nối được trợ lý, kiểm tra mạng');
    }
  }
}

/// Dùng khi chưa cấu hình Supabase (và khi test): trả lời cố định.
class MockChatRepository implements ChatRepository {
  @override
  Future<ChatReply> ask(List<ChatMessage> history) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final q = history.isEmpty ? '' : history.last.text.toLowerCase();
    if (q.contains('lịch trình') || q.contains('lên lịch')) {
      return ChatReply(
        'Mình xếp sẵn một lịch 1 ngày, bắt đầu sớm để kịp chợ nổi (chế độ Mock). '
        'Bấm thẻ bên dưới để xem chi tiết.',
        itinerary: ItineraryRequest(
          length: TripLength.fullDay,
          startMinute: ItineraryRequest.suggestedStart(const {}),
        ),
      );
    }
    return const ChatReply('Đây là câu trả lời mẫu (chế độ Mock). '
        'Chạy app với env.json để hỏi trợ lý AI thật.');
  }
}
