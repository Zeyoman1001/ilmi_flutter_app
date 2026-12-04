import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers.dart';

/// UC001 accessibility modes. SRS: "User can only check one".
/// BR01: the real effect will come from a third-party tool chosen at design
/// stage; here a few modes are mapped to Flutter theme/media tweaks.
enum AccessibilityMode { none, epilepsy, visual, cognitive, motor, colorblind, dyslexia, adhd, blindness, tts }

extension AccessibilityModeX on AccessibilityMode {
  String get key => switch (this) {
        AccessibilityMode.none => '',
        AccessibilityMode.epilepsy => 'a11y.epilepsy',
        AccessibilityMode.visual => 'a11y.visual',
        AccessibilityMode.cognitive => 'a11y.cognitive',
        AccessibilityMode.motor => 'a11y.motor',
        AccessibilityMode.colorblind => 'a11y.colorblind',
        AccessibilityMode.dyslexia => 'a11y.dyslexia',
        AccessibilityMode.adhd => 'a11y.adhd',
        AccessibilityMode.blindness => 'a11y.blindness',
        AccessibilityMode.tts => 'a11y.tts',
      };

  bool get reducesMotion =>
      this == AccessibilityMode.epilepsy || this == AccessibilityMode.adhd || this == AccessibilityMode.cognitive;
  double get textScale => switch (this) {
        AccessibilityMode.visual => 1.25,
        AccessibilityMode.dyslexia || AccessibilityMode.motor => 1.1,
        _ => 1.0,
      };
  bool get highContrast => this == AccessibilityMode.visual || this == AccessibilityMode.colorblind;
}

class AppSettings {
  const AppSettings({
    required this.languageCode,
    this.accessibility = AccessibilityMode.none,
    this.onboardingDone = false,
    this.quickLoginUserId,
    this.quickLoginEmail,
    this.quickLoginOffered = false,
  });

  final String languageCode;
  final AccessibilityMode accessibility;
  final bool onboardingDone;

  /// Account that has Quick Login on this device (BR07: one per device).
  final String? quickLoginUserId;
  final String? quickLoginEmail;

  /// ALT002: Quick Login is offered once after the first successful login.
  final bool quickLoginOffered;

  Locale get locale => Locale(languageCode);
  bool get quickLoginEnabled => quickLoginUserId != null;

  AppSettings copyWith({
    String? languageCode,
    AccessibilityMode? accessibility,
    bool? onboardingDone,
    String? quickLoginUserId,
    String? quickLoginEmail,
    bool clearQuickLogin = false,
    bool? quickLoginOffered,
  }) =>
      AppSettings(
        languageCode: languageCode ?? this.languageCode,
        accessibility: accessibility ?? this.accessibility,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        quickLoginUserId: clearQuickLogin ? null : (quickLoginUserId ?? this.quickLoginUserId),
        quickLoginEmail: clearQuickLogin ? null : (quickLoginEmail ?? this.quickLoginEmail),
        quickLoginOffered: quickLoginOffered ?? this.quickLoginOffered,
      );
}

class SettingsController extends Notifier<AppSettings> {
  static const _kLang = 'settings.language';
  static const _kA11y = 'settings.accessibility';
  static const _kOnboarding = 'settings.onboardingDone';
  static const _kQuickUser = 'settings.quickLoginUserId';
  static const _kQuickEmail = 'settings.quickLoginEmail';
  static const _kQuickOffered = 'settings.quickLoginOffered';

  @override
  AppSettings build() {
    final p = ref.watch(sharedPrefsProvider);
    // UC001: default language follows the device language.
    final device = PlatformDispatcher.instance.locale.languageCode;
    return AppSettings(
      languageCode: p.getString(_kLang) ?? (device == 'ar' ? 'ar' : 'en'),
      accessibility: AccessibilityMode.values.byName(p.getString(_kA11y) ?? 'none'),
      onboardingDone: p.getBool(_kOnboarding) ?? false,
      quickLoginUserId: p.getString(_kQuickUser),
      quickLoginEmail: p.getString(_kQuickEmail),
      quickLoginOffered: p.getBool(_kQuickOffered) ?? false,
    );
  }

  SharedPreferences get _p => ref.read(sharedPrefsProvider);

  Future<void> setLanguage(String code) async {
    state = state.copyWith(languageCode: code);
    await _p.setString(_kLang, code);
  }

  Future<void> setAccessibility(AccessibilityMode mode) async {
    state = state.copyWith(accessibility: mode);
    await _p.setString(_kA11y, mode.name);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingDone: true);
    await _p.setBool(_kOnboarding, true);
  }

  Future<void> setQuickLogin(String userId, String email) async {
    state = state.copyWith(quickLoginUserId: userId, quickLoginEmail: email, quickLoginOffered: true);
    await _p.setString(_kQuickUser, userId);
    await _p.setString(_kQuickEmail, email);
    await _p.setBool(_kQuickOffered, true);
  }

  Future<void> clearQuickLogin() async {
    state = state.copyWith(clearQuickLogin: true);
    await _p.remove(_kQuickUser);
    await _p.remove(_kQuickEmail);
  }

  Future<void> markQuickLoginOffered() async {
    state = state.copyWith(quickLoginOffered: true);
    await _p.setBool(_kQuickOffered, true);
  }
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);
