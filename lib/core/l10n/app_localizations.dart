import 'package:material_ui/material_ui.dart';

import 'strings_account.dart';
import 'strings_ar.dart';
import 'strings_auth.dart';
import 'strings_content.dart';
import 'strings_en.dart';
import 'strings_entry.dart';
import 'strings_family.dart';
import 'strings_support.dart';

/// Base strings plus the per-feature files added for the Figma redesign.
final Map<String, String> _en = {...stringsEn, ...entryEn, ...authEn, ...contentEn, ...familyEn, ...accountEn, ...supportEn};
final Map<String, String> _ar = {...stringsAr, ...entryAr, ...authAr, ...contentAr, ...familyAr, ...accountAr, ...supportAr};

/// Lightweight map-based localization (no code generation needed).
/// Keys include the SRS message codes (ERRxxx, INFxxx, CONxxx, GSR06...) so
/// backend errors and business messages can be shown in both languages
/// (NFR0010).
class AppLocalizations {
  AppLocalizations(this.locale);
  final Locale locale;

  static const supportedLocales = [Locale('en'), Locale('ar')];

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  static const delegate = _Delegate();

  Map<String, String> get _map => locale.languageCode == 'ar' ? _ar : _en;

  bool get isArabic => locale.languageCode == 'ar';

  /// Translate [key]; `{name}` placeholders are replaced from [args].
  String t(String key, [Map<String, String>? args]) {
    var s = _map[key] ?? _en[key] ?? key;
    args?.forEach((k, v) => s = s.replaceAll('{$k}', v));
    return s;
  }
}

class _Delegate extends LocalizationsDelegate<AppLocalizations> {
  const _Delegate();
  @override
  bool isSupported(Locale l) => ['en', 'ar'].contains(l.languageCode);
  @override
  Future<AppLocalizations> load(Locale l) async => AppLocalizations(l);
  @override
  bool shouldReload(_Delegate old) => false;
}

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  String tr(String key, [Map<String, String>? args]) => l10n.t(key, args);
  String get lang => l10n.locale.languageCode;
}
