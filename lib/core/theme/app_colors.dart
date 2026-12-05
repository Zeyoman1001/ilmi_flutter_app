import 'package:material_ui/material_ui.dart';

/// Palette taken from the SRS wireframes (ilmi purple brand).
/// ASM04: wireframes are mockups - replace with the final UX tokens later.
class AppColors {
  AppColors._();

  static const primary = Color(0xFF9D6BBB); // buttons, active tabs
  static const primaryDark = Color(0xFF6B55A5); // headers / pressed
  static const primaryLight = Color(0xFFF5EEFA); // selected tiles, chips
  static const primaryBorder = Color(0xFFC9A9DD);

  static const background = Color(0xFFF3F5F9);
  static const surface = Colors.white;
  static const border = Color(0xFFD9DEE7);
  static const divider = Color(0xFFEDF0F4);

  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF6B7280);
  static const textHint = Color(0xFF9CA3AF);

  static const success = Color(0xFF16A34A);
  static const successLight = Color(0xFFE7F7EE);
  static const warning = Color(0xFFD97706);
  static const warningLight = Color(0xFFFFF4E0);
  static const danger = Color(0xFFDC2626);
  static const dangerLight = Color(0xFFFDECEC);

  static const dark = Color(0xFF111827); // "Quick Login with passcode" button
}
