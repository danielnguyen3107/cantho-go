// Thử tải cho Edge Function "chat": gửi nhiều câu hỏi song song, đo độ trễ.
//
// Chạy (ở thư mục cantho_go):
//   dart run tool/load_test.dart                    # 20 lượt, 5 song song
//   dart run tool/load_test.dart 40 10              # 40 lượt, 10 song song
//
// Đọc SUPABASE_URL, SUPABASE_ANON_KEY từ env.json.
// LƯU Ý HẠN MỨC: mỗi lượt KHÔNG trúng cache = 1 lần gọi Gemini (gói miễn phí
// có giới hạn/ngày). Bộ câu hỏi lặp lại có chủ đích để đo hiệu quả cache.
// Giới hạn tần suất (mặc định 8 lượt/phút/người) sẽ trả 429 khi chạy nhiều —
// đó là hành vi ĐÚNG; tạm nâng RATE_PER_MINUTE trong Secrets nếu muốn đo thuần tải.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

const questions = [
  'Chợ nổi Cái Răng nên đi lúc mấy giờ?',
  'Gần Bến Ninh Kiều có quán gì ngon?',
  'Vé vào Nhà cổ Bình Thủy bao nhiêu?',
  'Bún mắm Chợ Sắt bán lúc mấy giờ?',
  'Đình Bình Thủy có lễ hội gì?',
];

Future<void> main(List<String> args) async {
  final total = args.isNotEmpty ? int.parse(args[0]) : 20;
  final concurrency = args.length > 1 ? int.parse(args[1]) : 5;

  final env = jsonDecode(await File('env.json').readAsString()) as Map;
  final url = Uri.parse('${env['SUPABASE_URL']}/functions/v1/chat');
  final key = env['SUPABASE_ANON_KEY'] as String;

  final latencies = <int>[];
  final statuses = <int, int>{};
  var cached = 0;
  var next = 0;
  final client = http.Client();
  final started = DateTime.now();

  Future<void> worker() async {
    while (true) {
      final i = next++;
      if (i >= total) return;
      final q = questions[i % questions.length];
      final sw = Stopwatch()..start();
      try {
        final res = await client
            .post(
              url,
              headers: {
                'apikey': key,
                'Authorization': 'Bearer $key',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'messages': [
                  {'role': 'user', 'content': q},
                ],
              }),
            )
            .timeout(const Duration(seconds: 60));
        sw.stop();
        statuses[res.statusCode] = (statuses[res.statusCode] ?? 0) + 1;
        if (res.statusCode == 200) {
          latencies.add(sw.elapsedMilliseconds);
          if ((jsonDecode(res.body) as Map)['cached'] == true) cached++;
        }
        stdout.writeln('#${i + 1} ${res.statusCode} ${sw.elapsedMilliseconds}ms  $q');
      } catch (e) {
        statuses[-1] = (statuses[-1] ?? 0) + 1;
        stdout.writeln('#${i + 1} LỖI $e');
      }
    }
  }

  await Future.wait(List.generate(concurrency, (_) => worker()));
  client.close();

  latencies.sort();
  int pct(double p) => latencies.isEmpty
      ? 0
      : latencies[((latencies.length - 1) * p).round()];
  final secs = DateTime.now().difference(started).inMilliseconds / 1000;

  stdout
    ..writeln('\n===== KẾT QUẢ =====')
    ..writeln('Tổng: $total lượt, $concurrency song song, ${secs.toStringAsFixed(1)} giây '
        '(${(total / secs).toStringAsFixed(2)} lượt/giây)')
    ..writeln('Mã trả về: $statuses   (-1 = lỗi mạng/timeout)')
    ..writeln('Thành công: ${latencies.length}, trong đó trúng cache: $cached')
    ..writeln('Độ trễ (thành công): p50 ${pct(0.5)}ms, p95 ${pct(0.95)}ms, '
        'max ${latencies.isEmpty ? 0 : latencies.last}ms');
}
