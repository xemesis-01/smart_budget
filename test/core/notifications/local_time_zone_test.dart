import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/notifications/debt_loan_notification_service.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('les fuseaux d’Afrique de l’Ouest sont reconnus', () {
    for (final zone in ['Africa/Bamako', 'Africa/Dakar', 'Africa/Abidjan']) {
      DebtLoanNotificationService.setLocalTimeZone(zone);
      expect(tz.local.name, zone);
    }
  });

  test('un fuseau inconnu ne bloque pas les notifications', () {
    DebtLoanNotificationService.setLocalTimeZone('Inconnu/Ville');
    expect(tz.local, tz.UTC);
  });
}
