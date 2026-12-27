
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/features/security/pin_service.dart';

void main() {
  late PinService pinService;

  setUp(() {
    pinService = PinService();
  });

  group('Validation du code PIN', () {
    test('Refuse un PIN de moins de 4 chiffres', () async {
      expect(
        await pinService.verifyPin('123'),
        false,
      );
    });

    test('Refuse un PIN de plus de 4 chiffres', () async {
      expect(
        await pinService.verifyPin('12345'),
        false,
      );
    });

    test('Refuse un PIN contenant des lettres', () async {
      expect(
        await pinService.verifyPin('12a4'),
        false,
      );
    });

    test('Refuse un PIN vide', () async {
      expect(
        await pinService.verifyPin(''),
        false,
      );
    });
  });
}
