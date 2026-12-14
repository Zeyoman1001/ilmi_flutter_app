import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/user_models.dart';
import '../repositories/repositories.dart';

/// HTTP implementation for MeController and LookupsController.
class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._api);
  final ApiClient _api;

  Map<String, dynamic> _j(dynamic d) => (d as Map).cast<String, dynamic>();
  List<DisabilityType> _list(dynamic d) =>
      (d as List).map((e) => DisabilityType.fromJson(_j(e))).toList();

  @override
  Future<UserProfile> getMe() async => UserProfile.fromJson(_j(await _api.get('/me')));

  @override
  Future<UserProfile> updateMe(UpdateProfileRequest r) async =>
      UserProfile.fromJson(_j(await _api.put('/me', body: r.toJson())));

  @override
  Future<UserSettings> getSettings() async => UserSettings.fromJson(_j(await _api.get('/me/settings')));

  @override
  Future<UserSettings> updateSettings(UserSettings s) async =>
      UserSettings.fromJson(_j(await _api.put('/me/settings', body: s.toJson())));

  @override
  Future<List<DisabilityType>> getAccessibilityNeeds() async =>
      _list(await _api.get('/me/accessibility-needs'));

  @override
  Future<List<DisabilityType>> updateAccessibilityNeeds(List<int> ids) async =>
      _list(await _api.put('/me/accessibility-needs', body: {'disabilityTypeIds': ids}));

  @override
  Future<void> selfUnlink() async {
    // TODO(backend): no self-unlink endpoint yet (UC015); api/family only lists and adds dependents.
    throw const AppException('err.notImplemented', code: 'client.not_available');
  }
}

class ApiLookupRepository implements LookupRepository {
  ApiLookupRepository(this._api);
  final ApiClient _api;

  @override
  Future<List<DisabilityType>> disabilityTypes() async => (await _api.get<List>('/lookups/disability-types'))
      .map((e) => DisabilityType.fromJson((e as Map).cast<String, dynamic>()))
      .toList();
}
