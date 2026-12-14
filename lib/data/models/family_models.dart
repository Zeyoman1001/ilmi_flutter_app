/// Family module models (UC013-UC017).
///
/// Backend api/family returns DependentDto { userId, firstName, lastName,
/// lifeStage, accountStatus, linkMethod (Created|QrScan|ManualCode), linkedAt }.
/// Email, date of birth and QR code are NOT returned (BR04), so they are
/// empty/null for dependents loaded from the real backend.
library;

import 'auth_models.dart';
import 'user_models.dart';

class Dependent {
  const Dependent({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.qrCode,
    this.dateOfBirth,
    this.gender,
    this.avatarId,
    this.accountStatus = AccountStatus.active,
    this.lifeStage = LifeStage.child,
    this.disabilityTypeIds = const [],
    this.linkMethod = 'Created',
  });

  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String qrCode;
  final DateTime? dateOfBirth;
  final String? gender;
  final int? avatarId;
  final AccountStatus accountStatus;
  final LifeStage lifeStage;
  final List<int> disabilityTypeIds;
  final String linkMethod;

  String get fullName => '$firstName $lastName';

  int? get age {
    final d = dateOfBirth;
    if (d == null) return null;
    final n = DateTime.now();
    var a = n.year - d.year;
    if (n.month < d.month || (n.month == d.month && n.day < d.day)) a--;
    return a;
  }

  factory Dependent.fromJson(Map<String, dynamic> j) => Dependent(
        userId: j['userId'] as String,
        firstName: j['firstName'] as String? ?? '',
        lastName: j['lastName'] as String? ?? '',
        email: j['email'] as String? ?? '',
        qrCode: j['qrCode'] as String? ?? '',
        dateOfBirth: j['dateOfBirth'] == null ? null : DateTime.parse(j['dateOfBirth'] as String),
        gender: j['gender'] as String?,
        avatarId: (j['avatarId'] as num?)?.toInt(),
        accountStatus: accountStatusFrom(j['accountStatus'] as String?),
        lifeStage: switch (j['lifeStage']) {
          'Teen' => LifeStage.teen,
          'Adult' => LifeStage.adult,
          _ => LifeStage.child,
        },
        disabilityTypeIds:
            (j['disabilityTypeIds'] as List? ?? []).map((e) => (e as num).toInt()).toList(),
        linkMethod: j['linkMethod'] as String? ?? 'Created',
      );
}

/// Add-dependent form (UC013). Mobile may duplicate the parent's (GSR013).
class AddDependentRequest {
  AddDependentRequest({
    this.firstName = '',
    this.lastName = '',
    this.dateOfBirth,
    this.gender,
    this.email = '',
    this.mobileCountryId = 1,
    this.mobileNationalNumber = '',
    this.disabilityTypeIds = const [],
  });

  String firstName;
  String lastName;
  DateTime? dateOfBirth;
  String? gender;
  String email;
  int mobileCountryId;
  String mobileNationalNumber;
  List<int> disabilityTypeIds;

  Map<String, dynamic> toJson() => {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'dateOfBirth': dateOfBirth == null ? null : dateOnly(dateOfBirth!),
        'gender': gender,
        'email': email.trim(),
        'mobileCountryId': mobileCountryId,
        'mobileNationalNumber': mobileNationalNumber.trim(),
        'disabilityTypeIds': disabilityTypeIds,
      };
}
