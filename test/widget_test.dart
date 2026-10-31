import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cantho_go/app.dart';

void main() {
  testWidgets('App khởi động và hiện danh sách địa điểm', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CanThoGoApp()));
    await tester.pumpAndSettle();

    expect(find.text('Khám phá Cần Thơ'), findsOneWidget);
    expect(find.text('Bến Ninh Kiều'), findsOneWidget);
  });
}
