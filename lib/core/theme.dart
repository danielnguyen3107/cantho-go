import 'package:flutter/material.dart';

// =============================================================================
// CầnThơ Go — hệ thống giao diện "Chợ nổi lúc rạng sáng"
//
// Màu lấy từ chính cảnh sông nước miền Tây:
//   Sương sông   #EDF1EA  nền app (sương sớm trên mặt sông)
//   Lá dừa nước  #2E5E3E  màu chính (rặng dừa nước hai bờ)
//   Phù sa       #7A6447  màu phụ, đường kẻ, tuyến đường (nước sông Hậu)
//   Mực ghe      #2B2118  chữ chính, thay màu đen (gỗ ghe sẫm màu)
//   Đỏ mắt ghe   #C2352A  CHỈ cho nút hành động chính (mắt vẽ ở mũi ghe)
//   Vàng trái thơm #F0B429 điểm nhấn nhỏ (hàng treo trên cây bẹo)
//
// Chữ: Be Vietnam Pro (dấu tiếng Việt chuẩn) cho mọi chữ;
//      Pangolin (nét viết tay như biển hiệu hàng quán) CHỈ cho tên địa điểm lớn.
// =============================================================================

/// Bảng màu gốc. Màn hình nên lấy màu qua Theme (colorScheme / AppPalette),
/// chỉ dùng trực tiếp ở đây và ở chỗ cần màu cố định (vd bầu trời theo giờ).
abstract final class AppColors {
  static const mist = Color(0xFFEDF1EA);
  static const coconut = Color(0xFF2E5E3E);
  static const silt = Color(0xFF7A6447);
  static const hullInk = Color(0xFF2B2118);
  static const boatEyeRed = Color(0xFFC2352A);
  static const pineapple = Color(0xFFF0B429);

  // Ban đêm trên bến: xanh rêu sẫm của mặt sông khi tắt nắng.
  static const nightRiver = Color(0xFF13201B);
}

/// Độ bo góc có phân cấp: vật thể lớn bo nhiều, chi tiết nhỏ bo ít.
abstract final class AppRadius {
  static const image = 20.0; // ảnh lớn, khung bầu trời
  static const sheet = 24.0; // bottom sheet
  static const card = 14.0; // thẻ
  static const control = 12.0; // nút, ô nhập
  static const tag = 8.0; // nhãn nhỏ
}

/// Màu riêng của app không có sẵn trong ColorScheme của Material.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.cta,
    required this.onCta,
    required this.water,
    required this.highlight,
    required this.onHighlight,
  });

  /// Nút hành động chính (Chỉ đường, Đi ngay). Dùng tiết kiệm.
  final Color cta;
  final Color onCta;

  /// Màu nước phù sa: tuyến đường trên bản đồ, đường kẻ trang trí.
  final Color water;

  /// Vàng trái thơm: huy hiệu "đang mở", marker quán ăn.
  final Color highlight;
  final Color onHighlight;

  static const light = AppPalette(
    cta: AppColors.boatEyeRed,
    onCta: Colors.white,
    water: AppColors.silt,
    highlight: AppColors.pineapple,
    onHighlight: AppColors.hullInk,
  );

  static const dark = AppPalette(
    cta: Color(0xFFC9443A), // chữ trắng đạt tương phản 4.8:1
    onCta: Colors.white,
    water: Color(0xFFC9AE84),
    highlight: AppColors.pineapple,
    onHighlight: AppColors.hullInk,
  );

  @override
  AppPalette copyWith({
    Color? cta,
    Color? onCta,
    Color? water,
    Color? highlight,
    Color? onHighlight,
  }) =>
      AppPalette(
        cta: cta ?? this.cta,
        onCta: onCta ?? this.onCta,
        water: water ?? this.water,
        highlight: highlight ?? this.highlight,
        onHighlight: onHighlight ?? this.onHighlight,
      );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      cta: Color.lerp(cta, other.cta, t)!,
      onCta: Color.lerp(onCta, other.onCta, t)!,
      water: Color.lerp(water, other.water, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      onHighlight: Color.lerp(onHighlight, other.onHighlight, t)!,
    );
  }
}

extension AppThemeX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}

/// Kiểu chữ biển hiệu viết tay — chỉ dùng cho tên địa điểm ở tiêu đề lớn.
TextStyle signageStyle(BuildContext context,
        {double size = 34, Color? color}) =>
    TextStyle(
      fontFamily: 'Pangolin',
      fontSize: size,
      height: 1.15,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );

/// Nút hành động chính màu đỏ mắt ghe (Chỉ đường, Đi ngay).
ButtonStyle ctaButtonStyle(BuildContext context) {
  final p = context.palette;
  return FilledButton.styleFrom(
    backgroundColor: p.cta,
    foregroundColor: p.onCta,
  );
}

class AppTheme {
  static const _font = 'BeVietnamPro';

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.coconut,
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFD3E4D0),
    onPrimaryContainer: Color(0xFF12301D),
    secondary: AppColors.silt,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE4DCCB),
    onSecondaryContainer: Color(0xFF3A2C1A),
    tertiary: Color(0xFF8A6200),
    onTertiary: Colors.white,
    tertiaryContainer: Color(0xFFFCE7B0),
    onTertiaryContainer: Color(0xFF4A3500),
    error: Color(0xFFB3261E),
    onError: Colors.white,
    surface: AppColors.mist,
    onSurface: AppColors.hullInk,
    onSurfaceVariant: Color(0xFF5A5046),
    surfaceContainerLowest: Color(0xFFF8FAF6),
    surfaceContainerLow: Color(0xFFF2F5EF),
    surfaceContainer: Color(0xFFE6EBE2),
    surfaceContainerHigh: Color(0xFFDFE5DA),
    surfaceContainerHighest: Color(0xFFD8DFD3),
    outline: Color(0xFF9C907F),
    outlineVariant: Color(0xFFCFD4C8),
    inverseSurface: AppColors.hullInk,
    onInverseSurface: AppColors.mist,
    inversePrimary: Color(0xFFB5D8B0),
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFB5D8B0),
    onPrimary: Color(0xFF133420),
    primaryContainer: AppColors.coconut,
    onPrimaryContainer: Color(0xFFD3E4D0),
    secondary: Color(0xFFD2BC98),
    onSecondary: Color(0xFF3A2C1A),
    secondaryContainer: Color(0xFF4E4030),
    onSecondaryContainer: Color(0xFFEDE1CC),
    tertiary: AppColors.pineapple,
    onTertiary: AppColors.hullInk,
    tertiaryContainer: Color(0xFF5C4300),
    onTertiaryContainer: Color(0xFFFCE7B0),
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    surface: AppColors.nightRiver,
    onSurface: Color(0xFFE7E3D8),
    onSurfaceVariant: Color(0xFFBEB6A6),
    surfaceContainerLowest: Color(0xFF0E1813),
    surfaceContainerLow: Color(0xFF1A2822),
    surfaceContainer: Color(0xFF1F2E27),
    surfaceContainerHigh: Color(0xFF25352D),
    surfaceContainerHighest: Color(0xFF2C3D34),
    outline: Color(0xFF8A8273),
    outlineVariant: Color(0xFF3F4A42),
    inverseSurface: Color(0xFFE7E3D8),
    onInverseSurface: AppColors.nightRiver,
    inversePrimary: AppColors.coconut,
  );

  /// Thang chữ (tỉ lệ ~1.2): ít cỡ, mỗi cỡ một vai trò rõ.
  static TextTheme _text(Color ink, Color soft) => TextTheme(
        displaySmall: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            height: 1.15,
            color: ink),
        headlineMedium: TextStyle(
            fontSize: 28, fontWeight: FontWeight.w700, height: 1.2, color: ink),
        headlineSmall: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            height: 1.25,
            color: ink),
        titleLarge: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w600, height: 1.3, color: ink),
        titleMedium: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            height: 1.35,
            color: ink),
        titleSmall: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.35,
            color: ink),
        bodyLarge: TextStyle(fontSize: 16, height: 1.55, color: ink),
        bodyMedium: TextStyle(fontSize: 15, height: 1.5, color: ink),
        bodySmall: TextStyle(fontSize: 13, height: 1.45, color: soft),
        labelLarge:
            TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ink),
        labelMedium:
            TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: ink),
        labelSmall:
            TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: soft),
      );

  static ThemeData _build(ColorScheme cs, AppPalette palette) {
    final text = _text(cs.onSurface, cs.onSurfaceVariant);
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      fontFamily: _font,
      textTheme: text,
      scaffoldBackgroundColor: cs.surface,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cs.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        indicatorColor: cs.primaryContainer,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelSmall!.copyWith(
            color: s.contains(WidgetState.selected)
                ? cs.onSurface
                : cs.onSurfaceVariant,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: cs.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: cs.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: controlShape,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: controlShape,
          minimumSize: const Size(0, 48),
          foregroundColor: cs.onSurface,
          side: BorderSide(color: cs.outline),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          textStyle: text.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cs.surfaceContainerLowest,
        selectedColor: cs.primaryContainer,
        side: BorderSide(color: cs.outlineVariant),
        labelStyle: text.labelMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tag),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cs.surfaceContainerLowest,
        hintStyle: text.bodyMedium!.copyWith(color: cs.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: cs.primary, width: 2),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: cs.secondary,
        titleTextStyle: text.labelMedium!.copyWith(color: cs.onSurfaceVariant),
        subtitleTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cs.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: cs.inverseSurface,
        contentTextStyle: text.bodyMedium!.copyWith(color: cs.onInverseSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cs.surfaceContainerLowest,
        foregroundColor: cs.primary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
      dividerTheme: DividerThemeData(color: cs.outlineVariant, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: cs.primary),
    );
  }

  static final light = _build(_lightScheme, AppPalette.light);
  static final dark = _build(_darkScheme, AppPalette.dark);
}
