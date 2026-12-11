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

  static const success = Color(0xFF16A34A);
  static const successLight = Color(0xFFE7F7EE);
  static const warning = Color(0xFFD97706);
  static const warningLight = Color(0xFFFFF4E0);
  static const danger = Color(0xFFDC2626);
  static const dangerLight = Color(0xFFFDECEC);

  static const dark = navy700; // "Quick Login with passcode" button
}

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

  /// Headings: "Loew Next Arabic ExtraBold".
  static TextStyle heading(double size, {Color color = AppColors.textPrimary, double? height}) =>
      TextStyle(fontFamily: family, fontSize: size, fontWeight: FontWeight.w800, color: color, height: height);
}
