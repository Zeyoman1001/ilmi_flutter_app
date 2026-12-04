import 'package:flutter_test/flutter_test.dart';
import 'package:ilmi_app/core/utils/validators.dart';

void main() {
  test('email validator', () {
    expect(Validators.email('demo@ilmi.sa'), isNull);
    expect(Validators.email('not-an-email'), isNotNull);
  });

  test('QR code must be 10 chars [0-9A-Z]', () {
    expect(Validators.qrCode('TEEN000001'), isNull);
    expect(Validators.qrCode('short'), isNotNull);
  });
}
