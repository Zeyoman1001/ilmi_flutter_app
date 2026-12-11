import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// App-wide look from the Figma design: navy text, seablue CTAs with
/// uppercase ExtraBold labels, 12px control radius, 16px card radius.
class AppTheme {
  AppTheme._();

  static const _radius = AppRadius.s;

  static const _buttonText = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 13,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.4,
  );

  static ThemeData light({bool highContrast = false, double textScale = 1}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy500,
      primary: highContrast ? AppColors.navy700 : AppColors.navy500,
      secondary: AppColors.seablue300,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: c, width: w),
        );

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(_radius));

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.surface,
      fontFamily: AppFonts.family,
      textTheme: const TextTheme(
        headlineLarge: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        headlineMedium: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        headlineSmall: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        titleLarge: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        titleMedium: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        bodyLarge: TextStyle(color: AppColors.textPrimary),
        bodyMedium: TextStyle(color: AppColors.textPrimary),
        bodySmall: TextStyle(color: AppColors.textSecondary),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.family,
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        border: border(AppColors.border),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.navy500, 1.5),
        // GSR07: missing mandatory fields get a red frame.
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger, 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: highContrast ? AppColors.navy700 : AppColors.seablue300,
          foregroundColor: highContrast ? Colors.white : AppColors.navy700,
          disabledBackgroundColor: AppColors.navyTint,
          disabledForegroundColor: AppColors.iconSecondary,
          minimumSize: const Size.fromHeight(52),
          textStyle: _buttonText,
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy500,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.navy100),
          textStyle: _buttonText,
          shape: shape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.navy500,
          textStyle: const TextStyle(fontFamily: AppFonts.family, fontWeight: FontWeight.w800),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      // What's on chips: selected = white with navy100 border, others = navy 10%.
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.navy500.withValues(alpha: 0.1),
        selectedColor: AppColors.surface,
        showCheckmark: false,
        side: WidgetStateBorderSide.resolveWith((s) => s.contains(WidgetState.selected)
            ? const BorderSide(color: AppColors.navy100)
            : BorderSide.none),
        shape: shape,
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.navy500),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.navy500 : null),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.navy500 : null),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.divider, space: 1),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
