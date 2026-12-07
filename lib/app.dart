import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'core/router.dart';
import 'core/theme.dart';

class CanThoGoApp extends StatelessWidget {
  const CanThoGoApp({super.key});

  /// Chiều rộng tối đa của app khi chạy trên màn hình lớn (web, máy tính bảng):
  /// giữ bố cục giống điện thoại thay vì kéo dãn toàn màn hình.
  static const _maxAppWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CầnThơ Go',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: appRouter,
      scrollBehavior: const _AppScrollBehavior(),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        if (mq.size.width <= _maxAppWidth + 40) return child!;
        return ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxAppWidth),
              child: MediaQuery(
                data: mq.copyWith(size: Size(_maxAppWidth, mq.size.height)),
                child: ClipRect(child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Mặc định Flutter chỉ cho VUỐT bằng ngón tay; trên web/máy tính, kéo bằng
/// chuột không cuộn được các danh sách ngang (băng chuyền, ảnh...).
/// Cho phép thêm chuột và touchpad để dùng được cả khi demo trên Chrome.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}
