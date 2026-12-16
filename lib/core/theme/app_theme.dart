import 'package:material_ui/material_ui.dart';

import '../state/settings_controller.dart';
import 'app_colors.dart';

/// App-wide look from the Figma design: navy text, seablue CTAs with
/// uppercase ExtraBold labels, 12px control radius, 16px card radius.
class AppTheme {
  AppTheme._();

  static const _radius = AppRadius.s;

  static TextStyle _buttonText({double size = 13}) => TextStyle(
        fontFamily: AppFonts.current,
        fontFamilyFallback: AppFonts.fallback,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: AppFonts.readable && !AppFonts.arabic ? 0.8 : 0.4,
      );

  /// [a11y] is the active UC001 mode; see AccessibilityModeX for what each flag means.
  /// AppFonts.readable and AppColors.colorSafe must already be set for it.
  static ThemeData light({AccessibilityMode a11y = AccessibilityMode.none}) {
    final highContrast = a11y.highContrast;
    final focus = a11y.focusOutlines;
    final large = a11y.largeTargets;
    // Bigger main buttons for motor (touch area) and cognitive (find the main action).
    final buttonHeight = large || a11y.emphasisedActions ? 60.0 : 52.0;
    final buttonText = _buttonText(size: a11y.emphasisedActions ? 15 : 13);
    final fieldBorder = highContrast ? AppColors.navy400 : AppColors.border;
    // Focused control: thick navy outline in visual/motor modes.
    final focusSide = BorderSide(color: AppColors.navy700, width: focus ? 3 : 0);
    WidgetStateProperty<BorderSide?> focusBorder(BorderSide? normal) => WidgetStateProperty.resolveWith(
        (s) => focus && s.contains(WidgetState.focused) ? focusSide : normal);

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
      fontFamily: AppFonts.current,
      fontFamilyFallback: AppFonts.fallback,
      visualDensity: large ? const VisualDensity(horizontal: 2, vertical: 2) : null,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      focusColor: focus ? AppColors.seablue200 : null,
      // Epilepsy / ADHD / cognitive: screens change without sliding or fading.
      pageTransitionsTheme: a11y.reducesMotion
          ? const PageTransitionsTheme(builders: {
              TargetPlatform.android: _NoTransitionsBuilder(),
              TargetPlatform.iOS: _NoTransitionsBuilder(),
            })
          : null,
      textTheme: _spaced(const TextTheme(
        headlineLarge: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        headlineMedium: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        headlineSmall: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        titleLarge: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        titleMedium: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        bodyLarge: TextStyle(color: AppColors.textPrimary),
        bodyMedium: TextStyle(color: AppColors.textPrimary),
        bodySmall: TextStyle(color: AppColors.textSecondary),
      )),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: AppFonts.heading(20),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: TextStyle(color: highContrast ? AppColors.textPrimary : AppColors.textSecondary),
        border: border(fieldBorder),
        enabledBorder: border(fieldBorder),
        focusedBorder: border(AppColors.navy500, focus ? 3 : 1.5),
        // GSR07: missing mandatory fields get a red frame.
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger, focus ? 3 : 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: highContrast ? AppColors.navy700 : AppColors.seablue300,
          foregroundColor: highContrast ? Colors.white : AppColors.navy700,
          disabledBackgroundColor: AppColors.navyTint,
          disabledForegroundColor: AppColors.iconSecondary,
          minimumSize: Size.fromHeight(buttonHeight),
          textStyle: buttonText,
          shape: shape,
        ).copyWith(side: focusBorder(null)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy500,
          minimumSize: Size.fromHeight(buttonHeight),
          textStyle: buttonText,
          shape: shape,
        ).copyWith(side: focusBorder(BorderSide(color: highContrast ? AppColors.navy500 : AppColors.navy100))),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.navy500,
          minimumSize: large ? const Size(64, 56) : null,
          textStyle: TextStyle(fontFamily: AppFonts.current, fontFamilyFallback: AppFonts.fallback, fontWeight: FontWeight.w800),
        ).copyWith(side: focusBorder(null)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: large ? const Size(56, 56) : null).copyWith(side: focusBorder(null)),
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
      extensions: [A11yTheme(largeTargets: large)],
    );
  }

  /// Dyslexia friendly mode: wider letter, word and line spacing on every text style.
  static TextTheme _spaced(TextTheme t) {
    if (!AppFonts.readable) return t;
    TextStyle? sp(TextStyle? s) => s?.copyWith(
        letterSpacing: AppFonts.letterSpacing, wordSpacing: AppFonts.wordSpacing, height: AppFonts.lineHeight);
    return t.copyWith(
      headlineLarge: sp(t.headlineLarge), headlineMedium: sp(t.headlineMedium), headlineSmall: sp(t.headlineSmall),
      titleLarge: sp(t.titleLarge), titleMedium: sp(t.titleMedium) ?? sp(const TextStyle()),
      titleSmall: sp(t.titleSmall) ?? sp(const TextStyle()),
      bodyLarge: sp(t.bodyLarge), bodyMedium: sp(t.bodyMedium), bodySmall: sp(t.bodySmall),
      labelLarge: sp(t.labelLarge) ?? sp(const TextStyle()),
      labelMedium: sp(t.labelMedium) ?? sp(const TextStyle()),
      labelSmall: sp(t.labelSmall) ?? sp(const TextStyle()),
    );
  }
}

/// Reduced motion: the new screen appears at once, with no slide or fade.
class _NoTransitionsBuilder extends PageTransitionsBuilder {
  const _NoTransitionsBuilder();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation, Widget child) =>
      child;
}
