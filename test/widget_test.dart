import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cantho_go/app.dart';

void main() {
  testWidgets('App mở vào Trang chủ và hiện địa điểm nổi bật', (tester) async {
    // Không truyền env.json khi test → app dùng dữ liệu Mock.
    await tester.pumpWidget(const ProviderScope(child: CanThoGoApp()));
    await tester.pumpAndSettle();

    expect(find.text('Khám phá Cần Thơ'), findsWidgets);
    expect(find.text('Địa điểm nổi bật'), findsOneWidget);
    expect(find.text('Bến Ninh Kiều'), findsWidgets);
    expect(find.text('Trang chủ'), findsOneWidget); // tab điều hướng
  });
}
