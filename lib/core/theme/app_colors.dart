import 'package:material_ui/material_ui.dart';

/// Design tokens from the Figma "UI ilmi app (EXT)" file (Look&Feel page).
///
/// The semantic names used across the app (primary, textPrimary, ...) are kept
/// and mapped onto the Figma palette so every screen picks up the new look.
class AppColors {
  AppColors._();

  // --- Figma palette -------------------------------------------------------
  static const navy700 = Color(0xFF07172D); // neutral black / text primary
  static const navy500 = Color(0xFF022B4B); // text action / bottom bar
  static const navy400 = Color(0xFF033964); // surface action secondary inverted
  static const navy100 = Color(0xFFC0CED8);
  static const navyTint = Color(0xFFE6EAED); // NEW tag / light fills

  static const seablue400 = Color(0xFF34C4E9);
  static const seablue300 = Color(0xFF67D3EE); // primary CTA (BOOK)
  static const seablue200 = Color(0xFF9AE1F4);
  static const seablue100 = Color(0xFFCCF0F9);

  static const lime500 = Color(0xFF9DAB15);
  static const lime400 = Color(0xFFC2D500);
  static const lime200 = Color(0xFFE0EA80);

  static const lavender400 = Color(0xFF9D6AB9);
  static const lavenderWcag = Color(0xFF6D378B);
  static const lavender25 = Color(0xFFF0E6F7);

  static const iconSecondary = Color(0xFF889EAF);
  static const iconDisabled = Color(0xFFC0C5CE);

  // --- Semantic names --------------------------------------------------------
  static const primary = navy500; // icons, links, active states
  static const primaryDark = navy700;
  static const primaryLight = Color(0xFFEDF1F5); // selected tiles, light chips
  static const primaryBorder = navy100;
  static const accent = seablue300; // filled buttons

  static const background = Color(0xFFF5F7F9);
  static const surface = Colors.white;
  static const border = Color(0xFFDADDE3);
  static const divider = Color(0xFFEDF0F4);

  static const textPrimary = navy700;
  static const textSecondary = Color(0xFF4B5362);
  static const textHint = iconSecondary;

  // Status colours. Colourblind mode (UC001) swaps the red/green pair, which
  // most colour-vision deficiencies confuse, for the Okabe-Ito blue/vermillion
  // pair. app.dart sets [colorSafe] from the settings before every build;
  // screens built after a mode change pick up the new values.
  static bool colorSafe = false;

  static Color get success => colorSafe ? const Color(0xFF0072B2) : const Color(0xFF16A34A);
  static Color get successLight => colorSafe ? const Color(0xFFE1F0FA) : const Color(0xFFE7F7EE);
  static Color get warning => colorSafe ? const Color(0xFFB07800) : const Color(0xFFD97706);
  static Color get warningLight => colorSafe ? const Color(0xFFFFF3D6) : const Color(0xFFFFF4E0);
  static Color get danger => colorSafe ? const Color(0xFFD55E00) : const Color(0xFFDC2626);
  static Color get dangerLight => colorSafe ? const Color(0xFFFBEADF) : const Color(0xFFFDECEC);

  /// The (*) after a mandatory field label (red, or vermillion in colourblind mode).
  static Color get requiredMark => colorSafe ? const Color(0xFFD55E00) : const Color(0xFFE81C07);

  static const dark = navy700; // "Quick Login with passcode" button
}

/// UC001 accessibility flags that widgets need while building. AppTheme adds
/// it to the theme, so widgets that read it rebuild when the mode changes.
class A11yTheme extends ThemeExtension<A11yTheme> {
  const A11yTheme({this.largeTargets = false});

  /// Motor impaired mode: custom round buttons grow to 56 dp.
  final bool largeTargets;

  @override
  A11yTheme copyWith({bool? largeTargets}) => A11yTheme(largeTargets: largeTargets ?? this.largeTargets);

  @override
  A11yTheme lerp(A11yTheme? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// Size of a custom round icon button: [base] normally, 56 dp in motor impaired mode.
double tapSize(BuildContext context, [double base = 40]) =>
    Theme.of(context).extension<A11yTheme>()?.largeTargets ?? false ? 56 : base;

/// Figma radius tokens.
class AppRadius {
  AppRadius._();
  static const xxs = 4.0;
  static const xs = 8.0;
  static const s = 12.0;
  static const m = 16.0;
}

/// Brand font. Figma uses Loew Next Arabic (commercial); Tajawal is a free
/// Latin + Arabic stand-in until the licensed font is delivered.
class AppFonts {
  AppFonts._();
  static const family = 'Tajawal';

  /// Dyslexia friendly mode (UC001): Atkinson Hyperlegible for Latin text,
  /// Tajawal for Arabic (the readable font has no Arabic glyphs).
  static const readableFamily = 'AtkinsonHyperlegible';
  static const fallback = [family];

  /// Set by app.dart from the settings, like [AppColors.colorSafe].
  static bool readable = false;

  /// App language is Arabic. Letter spacing breaks the joined Arabic script,
  /// so dyslexia mode then widens only word and line spacing.
  static bool arabic = false;

  static String get current => readable ? readableFamily : family;

  /// Extra spacing in dyslexia mode (letters, words, lines).
  static double? get letterSpacing => readable && !arabic ? 0.6 : null;
  static double? get wordSpacing => readable ? 2.5 : null;
  static double? get lineHeight => readable ? 1.5 : null;

  /// Headings: "Loew Next Arabic ExtraBold".
  static TextStyle heading(double size, {Color color = AppColors.textPrimary, double? height}) => TextStyle(
        fontFamily: current,
        fontFamilyFallback: fallback,
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: color,
        height: height ?? lineHeight,
        letterSpacing: letterSpacing,
        wordSpacing: wordSpacing,
      );
}
