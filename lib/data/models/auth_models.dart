/// DTOs of the Users & Identity module (backend: Application/Dtos/Dtos.cs).
/// JSON is camelCase; enums are strings; DateOnly is "yyyy-MM-dd".
library;

String dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// SessionDto - returned by login/verify-otp, login/external, register/external, quick-login/login.
class Session {
  const Session({
    required this.sessionId,
    required this.userId,
    required this.token,
    required this.issuedAt,
    required this.expiresAt,
  });

  final String sessionId;
  final String userId;
  final String token;
  final DateTime issuedAt;
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  factory Session.fromJson(Map<String, dynamic> j) => Session(
        sessionId: j['sessionId'] as String,
        userId: j['userId'] as String,
        token: j['token'] as String,
        issuedAt: DateTime.parse(j['issuedAt'] as String),
        expiresAt: DateTime.parse(j['expiresAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'userId': userId,
        'token': token,
        'issuedAt': issuedAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
      };
}

/// OtpRequestedDto - returned whenever an OTP is sent.
class OtpRequested {
  const OtpRequested({required this.expiresAt, required this.resendsRemaining});
  final DateTime expiresAt;
  final int resendsRemaining;

  factory OtpRequested.fromJson(Map<String, dynamic> j) => OtpRequested(
        expiresAt: DateTime.parse(j['expiresAt'] as String),
        resendsRemaining: (j['resendsRemaining'] as num?)?.toInt() ?? 0,
      );
}

/// RegisteredDto - POST /api/auth/register/verify (201).
class Registered {
  const Registered({required this.userId, required this.email, required this.passwordEmailed});
  final String userId;
  final String email;
  final bool passwordEmailed;

  factory Registered.fromJson(Map<String, dynamic> j) => Registered(
        userId: j['userId'] as String,
        email: j['email'] as String,
        passwordEmailed: j['passwordEmailed'] as bool? ?? false,
      );
}

/// Backend `OtpPurpose` values accepted by POST /api/auth/otp/resend.
enum OtpPurpose { registration, login, passwordReset, dependentCreation, emailChange }

extension OtpPurposeX on OtpPurpose {
  String get api => switch (this) {
        OtpPurpose.registration => 'Registration',
        OtpPurpose.login => 'Login',
        OtpPurpose.passwordReset => 'PasswordReset',
        OtpPurpose.dependentCreation => 'DependentCreation',
        OtpPurpose.emailChange => 'EmailChange',
      };
}

enum ExternalProvider { google, apple }

extension ExternalProviderX on ExternalProvider {
  String get api => this == ExternalProvider.google ? 'Google' : 'Apple';
}

/// Body of POST /api/auth/register/request (and, with provider fields,
/// POST /api/auth/register/external).
class RegistrationData {
  RegistrationData({
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.mobileCountryId = 1,
    this.mobileNationalNumber = '',
    this.dateOfBirth,
    this.gender,
    this.newsletterOptIn = false,
    this.disabilityTypeIds = const [],
    this.notifySpecialNeeds = false,
    this.language = 'en',
    this.acceptedTerms = false,
    this.provider,
    this.idToken,
  });

  String firstName;
  String lastName;
  String email;
  int mobileCountryId;
  String mobileNationalNumber;
  DateTime? dateOfBirth;
  String? gender; // "Male" | "Female" | null
  bool newsletterOptIn;
  List<int> disabilityTypeIds;
  bool notifySpecialNeeds; // SRS field; not yet in the backend contract
  String language;
  bool acceptedTerms;

  // Social sign-up (ALT003/ALT004)
  ExternalProvider? provider;
  String? idToken;

  bool get isExternal => provider != null;

  Map<String, dynamic> toJson() => {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'email': email.trim(),
        'mobileCountryId': mobileCountryId,
        'mobileNationalNumber': mobileNationalNumber.trim(),
        'dateOfBirth': dateOfBirth == null ? null : dateOnly(dateOfBirth!),
        'gender': gender,
        'newsletterOptIn': newsletterOptIn,
        'disabilityTypeIds': disabilityTypeIds.isEmpty ? null : disabilityTypeIds,
        'language': language,
        'acceptedTerms': acceptedTerms,
      };
}
