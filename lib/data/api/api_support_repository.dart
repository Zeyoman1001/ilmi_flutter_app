import '../../core/network/api_client.dart';
import '../../core/utils/lookups.dart';
import '../models/support_models.dart';
import '../repositories/repositories.dart';

/// HTTP implementation for SupportController (api/support). Public: the
/// bearer token, when present, links the ticket to the signed-in user.
class ApiSupportRepository implements SupportRepository {
  ApiSupportRepository(this._api);
  final ApiClient _api;

  Map<String, dynamic> _j(dynamic d) => (d as Map).cast<String, dynamic>();

  /// TicketTypeDto { id, code, nameEn, nameAr }.
  @override
  Future<List<LocalizedItem>> ticketTypes() async => (await _api.get<List>('/support/ticket-types'))
      .map((e) => _j(e))
      .map((j) => LocalizedItem((j['id'] as num).toInt(), j['nameEn']?.toString() ?? '',
          j['nameAr']?.toString() ?? '', code: j['code']?.toString()))
      .toList();

  /// POST api/support/tickets (201) -> TicketSubmittedDto { ticketId, ticketNumber, submittedAt }.
  /// The backend has no title (Q15) and no attachments on tickets yet, so
  /// [TicketRequest.title] and [TicketRequest.attachments] are not sent.
  @override
  Future<String> submit(TicketRequest t) async {
    final j = _j(await _api.post('/support/tickets', body: {
      'ticketTypeId': t.ticketTypeId,
      'firstName': t.firstName.trim(),
      'lastName': t.lastName.trim(),
      'email': t.email.trim(),
      'mobileCountryId': t.mobileCountryId,
      'mobileNationalNumber': t.mobileNationalNumber.trim(),
      'description': t.description.trim(),
    }));
    return j['ticketNumber'].toString().padLeft(5, '0');
  }
}
