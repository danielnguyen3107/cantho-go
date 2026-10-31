import 'package:flutter/material.dart';

/// Màu chủ đạo: xanh sông nước miền Tây.
class AppTheme {
  static const _seed = Color(0xFF0E7C66);

  static final light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: _seed),
  );

  static final dark = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
  );
}
