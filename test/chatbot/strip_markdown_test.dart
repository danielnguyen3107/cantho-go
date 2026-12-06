import 'package:cantho_go/features/chatbot/data/chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bỏ **đậm** và *nghiêng*, giữ nội dung', () {
    expect(stripMarkdown('Đi lúc **5:30–7:30** nhé'), 'Đi lúc 5:30–7:30 nhé');
    expect(stripMarkdown('*Lưu ý: giá có thể thay đổi*'),
        'Lưu ý: giá có thể thay đổi');
  });

  test('tiêu đề # và gạch đầu dòng *', () {
    expect(stripMarkdown('## Quán ăn\n* Lẩu mắm\n* Hủ tiếu'),
        'Quán ăn\n- Lẩu mắm\n- Hủ tiếu');
  });

  test('giữ nguyên dấu * đứng riêng (vd phép nhân)', () {
    expect(stripMarkdown('2 * 3 = 6'), '2 * 3 = 6');
  });
}
