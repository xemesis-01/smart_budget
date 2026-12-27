import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/database/services/debt_loan_service.dart';
import 'package:smart_budget/core/notifications/debt_reminder_plan.dart';

DebtLoanRecord _dossier(DateTime? dueDate) => DebtLoanRecord(
      id: 4,
      personName: 'Moussa',
      type: 'debt',
      initialAmount: 1000,
      repaidAmount: 0,
      abandonedAmount: 0,
      remainingAmount: 1000,
      description: null,
      createdAt: DateTime(2026),
      dueDate: dueDate,
      closedAt: null,
      abandonmentReason: null,
    );

void main() {
  final due = DateTime(2026, 12, 30);

  test('le jour de l’échéance, aucun retard n’est annoncé avant le lendemain',
      () {
    final reminders =
        planDebtReminders(_dossier(due), now: DateTime(2026, 12, 30, 7));

    expect(reminders.first.title, 'Échéance aujourd’hui');
    expect(reminders.first.date, DateTime(2026, 12, 30, 9));
    final late = reminders.skip(1).toList();
    expect(late.map((r) => r.title).toSet(), {'Dossier en retard'});
    expect(
      [for (final r in late) r.date],
      [for (var day = 31; day <= 36; day++) DateTime(2026, 12, day, 9)],
    );
    // Android would fire a repeated reminder today at 9:00.
    expect(reminders.any((r) => r.repeatsDaily), isFalse);
    expect(reminders.map((r) => r.id).toSet(), hasLength(reminders.length));
    expect(reminders.every((r) => r.id ~/ 10 == 4), isTrue);
    expect(reminders.any((r) => r.id % 10 == 5), isFalse,
        reason: 'réservé aux alertes de plafond');
  });

  test('après 9 h le jour de l’échéance, seuls les retards restent', () {
    final reminders =
        planDebtReminders(_dossier(due), now: DateTime(2026, 12, 30, 9, 1));
    expect(reminders, hasLength(6));
    expect(reminders.first.date, DateTime(2026, 12, 31, 9));
  });

  test('une échéance dépassée est rappelée chaque jour', () {
    for (final (hour, day) in [(7, 31), (9, 32), (20, 32)]) {
      final reminder = planDebtReminders(
        _dossier(due),
        now: DateTime(2026, 12, 31, hour),
      ).single;
      expect(reminder.title, 'Dossier en retard');
      expect(reminder.repeatsDaily, isTrue);
      expect(reminder.date, DateTime(2026, 12, day, 9));
    }
  });

  test('avant l’échéance, la veille et le jour même sont annoncés', () {
    final reminders =
        planDebtReminders(_dossier(due), now: DateTime(2026, 12, 20));
    expect(
      [for (final r in reminders) r.date],
      [DateTime(2026, 12, 29, 9), DateTime(2026, 12, 30, 9)],
    );
    expect(planDebtReminders(_dossier(null), now: due), isEmpty);
  });
}
