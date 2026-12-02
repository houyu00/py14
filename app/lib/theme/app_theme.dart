import 'package:flutter/material.dart';

/// 视觉规范：深青（比上一版更冷）＋暖金，冷灰纸底，标题用宋体。
class AppColors {
  static const pine = Color(0xFF19434A); // 主色：深青
  static const pineDeep = Color(0xFF102E34);
  static const gold = Color(0xFFD2A24C); // 强调
  static const green = Color(0xFF4C9A76); // 完成
  static const clay = Color(0xFFB4485A); // 警示 / 撤销
  static const gray = Color(0xFF8B8F8E);

  static const lightBg = Color(0xFFF4F6F5);
  static const lightCard = Colors.white;
  static const lightText = Color(0xFF1D2225);
  static const lightSub = Color(0xFF62696A);

  static const darkBg = Color(0xFF12171A);
  static const darkCard = Color(0xFF1C2226);
  static const darkText = Color(0xFFE9EDEC);
  static const darkSub = Color(0xFF9BA2A1);

  // 旧名保留，页面里大量引用
  static const wine = pine;
}

class AppTheme {
  static const double radius = 16;
  static const double bodySize = 15;
  static const double titleSize = 20;

  /// 标题字体家族：App 自带 Py14Serif（Noto Serif SC SemiBold 子集，OFL）。
  /// 子集外的生僻字再回退到系统宋体，最后才是无衬线。
  static const String serifFamily = 'Py14Serif';

  static const List<String> serifFallback = [
    'Noto Serif CJK SC',
    'Source Han Serif SC',
    'Songti SC',
    'SimSun',
    'serif',
  ];

  static TextStyle serif(TextStyle base, {double? fontSize, FontWeight? weight, double? height, Color? color}) {
    return base.copyWith(
      fontFamily: serifFamily,
      fontFamilyFallback: serifFallback,
      fontWeight: weight ?? base.fontWeight,
      fontSize: fontSize ?? base.fontSize,
      height: height ?? base.height,
      color: color ?? base.color,
      letterSpacing: 0.2,
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.pine,
      onPrimary: Colors.white,
      secondary: AppColors.gold,
      onSecondary: Color(0xFF2A2422),
      error: Color(0xFFB3261E),
      onError: Colors.white,
      surface: AppColors.lightCard,
      onSurface: AppColors.lightText,
    );
    return _base(scheme, AppColors.lightBg, AppColors.lightCard, AppColors.lightText);
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF7FB8A8),
      onPrimary: Color(0xFF0C211D),
      secondary: AppColors.gold,
      onSecondary: Color(0xFF1A1618),
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF690005),
      surface: AppColors.darkCard,
      onSurface: AppColors.darkText,
    );
    return _base(scheme, AppColors.darkBg, AppColors.darkCard, AppColors.darkText);
  }

  static ThemeData _base(ColorScheme scheme, Color bg, Color card, Color text) {
    final isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      fontFamily: null,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: serif(const TextStyle(), fontSize: titleSize, weight: FontWeight.w600, color: text),
        iconTheme: IconThemeData(color: text),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      dividerTheme: DividerThemeData(color: text.withValues(alpha: 0.08), thickness: 1, space: 1),
      textTheme: TextTheme(
        // 大标题走宋体，正文仍是系统无衬线
        displayLarge: serif(const TextStyle(), fontSize: 34, weight: FontWeight.w600, height: 1.25, color: text),
        displayMedium: serif(const TextStyle(), fontSize: 30, weight: FontWeight.w600, height: 1.25, color: text),
        headlineMedium: serif(const TextStyle(), fontSize: 30, weight: FontWeight.w600, height: 1.3, color: text),
        headlineSmall: serif(const TextStyle(), fontSize: 22, weight: FontWeight.w600, height: 1.3, color: text),
        titleLarge: serif(const TextStyle(), fontSize: titleSize, weight: FontWeight.w600, color: text),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: text),
        bodyMedium: TextStyle(fontSize: bodySize, height: 1.45, color: text),
        bodySmall: TextStyle(fontSize: 13, color: text.withValues(alpha: 0.6)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF232A2D) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: text.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.wine, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.5)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF3A3235) : const Color(0xFF2A2422),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      ),
      dialogTheme: DialogThemeData(backgroundColor: card, surfaceTintColor: Colors.transparent),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        indicatorColor: scheme.primary.withValues(alpha: 0.12),
        surfaceTintColor: Colors.transparent,
        height: 64,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12, color: text.withValues(alpha: 0.75))),
      ),
    );
  }
}
