import '../config/app_config.dart';
import 'lookups.dart';

/// Field validators. Each returns a message *key* (see AppStrings) or null.
class Validators {
  Validators._();

  static final _email = RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)+$');
  // Alphabetic only (Latin + Arabic letters, spaces, hyphen, apostrophe).
  static final _alpha = RegExp(r"^[A-Za-z\u0600-\u06FF\s'\-]+$");
  static final _digits = RegExp(r'^\d+$');

  static String? required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'GSR06' : null;

  static String? email(String? v) {
    if (required(v) != null) return 'GSR06';
    return _email.hasMatch(v!.trim()) ? null : 'ERR016';
  }

  static String? name(String? v) {
    if (required(v) != null) return 'GSR06';
    if (v!.trim().length > 250) return 'GSR04';
    return _alpha.hasMatch(v.trim()) ? null : 'validation.alphabetic';
  }

  /// GSR014: upper, lower, digit, special char, min 12.
  static String? password(String? v) {
    if (required(v) != null) return 'GSR06';
    final p = v!;
    final ok = p.length >= AppConfig.minPasswordLength &&
        p.contains(RegExp(r'[A-Z]')) &&
        p.contains(RegExp(r'[a-z]')) &&
        p.contains(RegExp(r'\d')) &&
        p.contains(RegExp(r'[^A-Za-z0-9]'));
    return ok ? null : 'ERR002';
  }

  /// GSR017: national number length checked against the selected country.
  static String? mobile(String? v, int countryId) {
    if (required(v) != null) return 'GSR06';
    final n = v!.trim();
    final c = Lookups.countryById(countryId);
    if (!_digits.hasMatch(n) || n.length < c.minLength || n.length > c.maxLength) {
      return 'ERR010';
    }
    return null;
  }

  static String? otp(String? v) {
    if (v == null || v.length != AppConfig.otpLength || !_digits.hasMatch(v)) {
      return 'ERR003';
    }
    return null;
  }

  static int ageOn(DateTime dob, [DateTime? on]) {
    final now = on ?? DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) age--;
    return age;
  }

  /// UC002 EX003: self-registration requires 13+; DOB not in the future (ERR017).
  static String? registrationDob(DateTime? dob) {
    if (dob == null) return 'GSR06';
    if (dob.isAfter(DateTime.now())) return 'ERR017';
    if (ageOn(dob) < 13) return 'ERR004';
    return null;
  }

  /// UC013 EX001: dependents must be 6-16.
  static String? dependentDob(DateTime? dob) {
    if (dob == null) return 'GSR06';
    if (dob.isAfter(DateTime.now())) return 'ERR017';
    final a = ageOn(dob);
    return (a < 6 || a > 16) ? 'ERR011' : null;
  }

  /// GSR016: QR id is 10 chars of 0-9 / A-Z.
  static String? qrCode(String? v) {
    final s = v?.trim().toUpperCase() ?? '';
    return RegExp(r'^[0-9A-Z]{10}$').hasMatch(s) ? null : 'ERR012';
  }
}
