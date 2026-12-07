/// Một tin nhắn trong cuộc trò chuyện (tầng Domain).
enum ChatRole { user, assistant }

class ChatMessage {
  const ChatMessage(this.role, this.text, {this.places = const []});

  final ChatRole role;
  final String text;

  /// Slug các địa điểm mà công cụ của trợ lý đã tra được (chế độ agentic).
  /// App dùng để hiện thẻ địa điểm bấm được dưới câu trả lời.
  final List<String> places;

  bool get isUser => role == ChatRole.user;

  Map<String, String> toJson() => {
        'role': role == ChatRole.user ? 'user' : 'assistant',
        'content': text,
      };
}

/// Giới hạn gửi lên server: câu hỏi ngắn, chỉ vài lượt gần nhất
/// → tiết kiệm token, không vượt hạn mức miễn phí.
const maxQuestionLength = 500;
const maxHistoryMessages = 8;

/// Lấy các tin gần nhất để gửi kèm làm ngữ cảnh.
List<ChatMessage> recentHistory(List<ChatMessage> all) =>
    all.length <= maxHistoryMessages
        ? List.of(all)
        : all.sublist(all.length - maxHistoryMessages);

/// Câu trả lời của trợ lý: chữ + danh sách địa điểm liên quan.
class ChatReply {
  const ChatReply(this.text, {this.places = const []});
  final String text;
  final List<String> places;
}
