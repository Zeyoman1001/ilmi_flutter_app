/// Contact us ticket (UC019). PROVISIONAL - Support module has no controller yet.
class TicketAttachment {
  const TicketAttachment({required this.name, required this.path, required this.size});
  final String name;
  final String path;
  final int size;
}

class TicketRequest {
  TicketRequest({
    this.ticketTypeId,
    this.title = '',
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.mobileCountryId = 1,
    this.mobileNationalNumber = '',
    this.description = '',
    List<TicketAttachment>? attachments,
  }) : attachments = attachments ?? [];

  int? ticketTypeId; // DDL01
  String title;
  String firstName;
  String lastName;
  String email;
  int mobileCountryId;
  String mobileNationalNumber;
  String description;
  final List<TicketAttachment> attachments;
}
