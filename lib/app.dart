import 'package:flutter/material.dart';

import 'core/router.dart';
import 'core/theme.dart';

class CanThoGoApp extends StatelessWidget {
  const CanThoGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CầnThơ Go',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: appRouter,
    );
  }
}
