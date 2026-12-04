/// Profile DTOs (backend MeController / LookupsController).
library;

enum LifeStage { child, teen, adult }

enum AccountStatus { active, pendingActivation, deactivated }

LifeStage _lifeStage(String? s) => switch (s) {
      'Child' => LifeStage.child,
      'Teen' => LifeStage.teen,
      _ => LifeStage.adult,
    };

AccountStatus accountStatusFrom(String? s) => switch (s) {
      'PendingActivation' => AccountStatus.pendingActivation,
      'Deactivated' => AccountStatus.deactivated,
      _ => AccountStatus.active,
    };

/// RuleDto: { id, code, nameEn, nameAr }. Codes: Child, Teen, Adult, Parent, RegistrationOfficer.
class Rule {
  const Rule({required this.id, required this.code, this.nameEn, this.nameAr});
  final int id;
  final String code;
  final String? nameEn;
  final String? nameAr;

  factory Rule.fromJson(Map<String, dynamic> j) => Rule(
        id: (j['id'] as num).toInt(),
        code: j['code'] as String,
        nameEn: j['nameEn'] as String?,
        nameAr: j['nameAr'] as String?,
      );
}

/// UserProfileDto - GET /api/me.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.userType = 'External',
    this.mobileE164,
    this.dateOfBirth,
    this.gender,
    this.lifeStage = LifeStage.adult,
    this.accountStatus = AccountStatus.active,
    this.isActive = true,
    this.qrCode,
    this.avatarId,
    this.marketingEmailsOptIn = false,
    this.newsletterOptIn = false,
    this.activationExpiresAt,
    this.rules = const [],
    this.isLinkedToParent = false,
    this.isExternalAccount = false,
  });

  final String id;
  final String userType; // External | Internal (how the account was created)
  final String firstName;
  final String lastName;
  final String email;
  final String? mobileE164;
  final DateTime? dateOfBirth;
  final String? gender;
  final LifeStage lifeStage;
  final AccountStatus accountStatus;
  final bool isActive;
  final String? qrCode;
  final int? avatarId;
  final bool marketingEmailsOptIn;
  final bool newsletterOptIn;
  final DateTime? activationExpiresAt;
  final List<Rule> rules;

  /// Not in the backend DTO yet (Family module has no controller). Drives the
  /// UC015 self-unlink option (BR07: shown only for adults linked to parents).
  final bool isLinkedToParent;

  /// Registered through Google/Apple: email is not editable (UC007).
  /// TODO: backend DTO does not expose this yet.
  final bool isExternalAccount;

  String get fullName => '$firstName $lastName'.trim();
  bool hasRule(String code) => rules.any((r) => r.code == code);
  bool get isParent => hasRule('Parent');
  bool get isAdult => lifeStage == LifeStage.adult;

  /// Only adults/parents manage family (UC013/UC014/UC016/UC017).
  bool get canManageFamily => isAdult;
  bool get canSelfUnlink => isAdult && isLinkedToParent;

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: j['id'] as String,
        userType: j['userType'] as String? ?? 'External',
        firstName: j['firstName'] as String? ?? '',
        lastName: j['lastName'] as String? ?? '',
        email: j['email'] as String? ?? '',
        mobileE164: j['mobileE164'] as String?,
        dateOfBirth: j['dateOfBirth'] == null ? null : DateTime.parse(j['dateOfBirth'] as String),
        gender: j['gender'] as String?,
        lifeStage: _lifeStage(j['lifeStage'] as String?),
        accountStatus: accountStatusFrom(j['accountStatus'] as String?),
        isActive: j['isActive'] as bool? ?? true,
        qrCode: j['qrCode'] as String?,
        avatarId: (j['avatarId'] as num?)?.toInt(),
        marketingEmailsOptIn: j['marketingEmailsOptIn'] as bool? ?? false,
        newsletterOptIn: j['newsletterOptIn'] as bool? ?? false,
        activationExpiresAt: j['activationExpiresAt'] == null
            ? null
            : DateTime.parse(j['activationExpiresAt'] as String),
        rules: (j['rules'] as List? ?? [])
            .map((e) => Rule.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  UserProfile copyWith({
    String? firstName,
    String? lastName,
    String? gender,
    int? avatarId,
    bool? marketingEmailsOptIn,
    bool? newsletterOptIn,
    List<Rule>? rules,
    bool? isLinkedToParent,
  }) =>
      UserProfile(
        id: id,
        userType: userType,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        email: email,
        mobileE164: mobileE164,
        dateOfBirth: dateOfBirth,
        gender: gender ?? this.gender,
        lifeStage: lifeStage,
        accountStatus: accountStatus,
        isActive: isActive,
        qrCode: qrCode,
        avatarId: avatarId ?? this.avatarId,
        marketingEmailsOptIn: marketingEmailsOptIn ?? this.marketingEmailsOptIn,
        newsletterOptIn: newsletterOptIn ?? this.newsletterOptIn,
        activationExpiresAt: activationExpiresAt,
        rules: rules ?? this.rules,
        isLinkedToParent: isLinkedToParent ?? this.isLinkedToParent,
        isExternalAccount: isExternalAccount,
      );
}

/// PUT /api/me body.
class UpdateProfileRequest {
  const UpdateProfileRequest({required this.firstName, required this.lastName, this.gender, this.avatarId});
  final String firstName;
  final String lastName;
  final String? gender;
  final int? avatarId;

  Map<String, dynamic> toJson() =>
      {'firstName': firstName, 'lastName': lastName, 'gender': gender, 'avatarId': avatarId};
}

/// GET/PUT /api/me/settings.
class UserSettings {
  const UserSettings({this.language = 'en', this.marketingEmailsOptIn = false, this.newsletterOptIn = false});
  final String language;
  final bool marketingEmailsOptIn;
  final bool newsletterOptIn;

  factory UserSettings.fromJson(Map<String, dynamic> j) => UserSettings(
        language: j['language'] as String? ?? 'en',
        marketingEmailsOptIn: j['marketingEmailsOptIn'] as bool? ?? false,
        newsletterOptIn: j['newsletterOptIn'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'language': language,
        'marketingEmailsOptIn': marketingEmailsOptIn,
        'newsletterOptIn': newsletterOptIn,
      };

  UserSettings copyWith({String? language, bool? marketingEmailsOptIn, bool? newsletterOptIn}) =>
      UserSettings(
        language: language ?? this.language,
        marketingEmailsOptIn: marketingEmailsOptIn ?? this.marketingEmailsOptIn,
        newsletterOptIn: newsletterOptIn ?? this.newsletterOptIn,
      );
}

/// DisabilityTypeDto - GET /api/lookups/disability-types.
class DisabilityType {
  const DisabilityType({required this.id, required this.code, required this.nameEn, required this.nameAr, this.sortOrder = 0});
  final int id;
  final String code;
  final String nameEn;
  final String nameAr;
  final int sortOrder;
  String name(String lang) => lang == 'ar' ? nameAr : nameEn;

  factory DisabilityType.fromJson(Map<String, dynamic> j) => DisabilityType(
        id: (j['id'] as num).toInt(),
        code: j['code'] as String? ?? '',
        nameEn: j['nameEn'] as String? ?? '',
        nameAr: j['nameAr'] as String? ?? '',
        sortOrder: (j['sortOrder'] as num?)?.toInt() ?? 0,
      );
}
