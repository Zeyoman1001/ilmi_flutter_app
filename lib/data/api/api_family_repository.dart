import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/auth_models.dart';
import '../models/family_models.dart';
import '../models/user_models.dart';
import '../repositories/repositories.dart';

/// HTTP implementation for FamilyController (api/family).
///
/// The backend covers Add Dependent (UC013) and the family list only. Linking
/// an existing profile by QR code (UC014) and unlinking (UC016) have no
/// endpoints yet and throw `err.notImplemented`.
class ApiFamilyRepository implements FamilyRepository {
  ApiFamilyRepository(this._api, {required String Function() language}) : _language = language;
  final ApiClient _api;
  final String Function() _language;

  Map<String, dynamic> _j(dynamic d) => (d as Map).cast<String, dynamic>();

  /// FamilyDto { dependents: DependentDto[] }.
  List<Dependent> _family(dynamic d) =>
      (_j(d)['dependents'] as List? ?? const []).map((e) => Dependent.fromJson(_j(e))).toList();

  /// RequestAddDependentCommand: the self-registration fields; the Parent
  /// accepts the terms on the dependent's behalf.
  Map<String, dynamic> _body(AddDependentRequest r) => {
        ...r.toJson(),
        'disabilityTypeIds': r.disabilityTypeIds.isEmpty ? null : r.disabilityTypeIds,
        'newsletterOptIn': false,
        'language': _language(),
        'acceptedTerms': true,
      };

  /// In this flow an existing email means the dependent already has an
  /// account (ERR024: link the existing profile instead).
  Never _rethrow(AppException e) {
    if (e.code == 'registration.email_taken') {
      throw AppException('ERR024', code: e.code, status: e.status, detail: e.detail);
    }
    throw e;
  }

  @override
  Future<List<Dependent>> dependents() async => _family(await _api.get('/family'));

  /// POST api/family/dependents -> AddDependentCodeSentDto { expiresAt, resendsRemaining }.
  /// The code is emailed to the DEPENDENT's address. Calling this again with
  /// the same data is also how the code is resent (otp/resend does not accept
  /// the DependentCreation purpose); the backend enforces a 60 s cooldown.
  @override
  Future<OtpRequested> requestAddDependent(AddDependentRequest request) async {
    try {
      return OtpRequested.fromJson(_j(await _api.post('/family/dependents', body: _body(request))));
    } on AppException catch (e) {
      _rethrow(e);
    }
  }

  /// POST api/family/dependents/verify (201) -> DependentAddedDto
  /// { messageCode: INF006, dependentUserId, passwordEmailed, family }.
  @override
  Future<Dependent> verifyAddDependent(AddDependentRequest request, String code) async {
    final dynamic res;
    try {
      res = await _api.post('/family/dependents/verify', body: {'email': request.email.trim(), 'code': code});
    } on AppException catch (e) {
      _rethrow(e);
    }
    final j = _j(res);
    final id = j['dependentUserId']?.toString();
    final family = j['family'] == null ? const <Dependent>[] : _family(j['family']);
    final listed = family.where((d) => d.userId == id).firstOrNull;
    // Enrich with what the parent just typed (the list DTO omits these).
    return Dependent(
      userId: id ?? '',
      firstName: listed?.firstName ?? request.firstName.trim(),
      lastName: listed?.lastName ?? request.lastName.trim(),
      email: request.email.trim(),
      qrCode: '',
      dateOfBirth: request.dateOfBirth,
      gender: request.gender,
      accountStatus: listed?.accountStatus ?? AccountStatus.active,
      lifeStage: listed?.lifeStage ?? LifeStage.child,
      disabilityTypeIds: request.disabilityTypeIds,
      linkMethod: listed?.linkMethod ?? 'Created',
    );
  }

  @override
  Future<Dependent> linkByQrCode(String qrCode) async =>
      throw const AppException('err.notImplemented', code: 'client.not_available'); // UC014: no endpoint yet

  @override
  Future<void> unlink(String dependentUserId) async =>
      throw const AppException('err.notImplemented', code: 'client.not_available'); // UC016: no endpoint yet
}
