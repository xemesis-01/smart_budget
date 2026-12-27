import '../database/services/debt_loan_service.dart';

/// A reminder to schedule at [date], in local time.
class DebtReminder {
  final int id;
  final String title;
  final String body;
  final DateTime date;

  /// Android ignores the day of a repeated reminder and starts at the next
  /// 9:00: only use it when that is already the right day.
  final bool repeatsDaily;

  const DebtReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.date,
    this.repeatsDaily = false,
  });
}

const _reminderHour = 9;

/// Last digit of the ids of the late reminders, one per day planned on the due
/// day. The next opening of the app replaces them with a daily one.
/// 5 is left out: it belongs to the category limit alerts.
const _lateIds = [3, 4, 6, 7, 8, 9];

/// Reminders of an unpaid [dossier], from [now] in local time.
List<DebtReminder> planDebtReminders(
  DebtLoanRecord dossier, {
  required DateTime now,
}) {
  final due = dossier.dueDate;
  if (due == null) return const [];

  DateTime dayAfterDue(int days) =>
      DateTime(due.year, due.month, due.day + days, _reminderHour);
  final dueDay = DateTime(due.year, due.month, due.day);
  final today = DateTime(now.year, now.month, now.day);
  final type =
      dossier.type == 'debt' ? 'dette à rembourser' : 'prêt à recevoir';

  DebtReminder late(int index, DateTime date, {bool repeatsDaily = false}) =>
      DebtReminder(
        id: dossier.id * 10 + _lateIds[index],
        title: 'Dossier en retard',
        body: 'L’échéance de ${dossier.personName} est dépassée. '
            'Pense à mettre à jour ce dossier.',
        date: date,
        repeatsDaily: repeatsDaily,
      );

  if (dueDay.isBefore(today)) {
    var next = DateTime(now.year, now.month, now.day, _reminderHour);
    if (!next.isAfter(now)) {
      next = DateTime(now.year, now.month, now.day + 1, _reminderHour);
    }
    return [late(0, next, repeatsDaily: true)];
  }

  return [
    DebtReminder(
      id: dossier.id * 10 + 1,
      title: 'Échéance demain',
      body: 'Demain, échéance du dossier de ${dossier.personName} : $type.',
      date: dayAfterDue(-1),
    ),
    DebtReminder(
      id: dossier.id * 10 + 2,
      title: 'Échéance aujourd’hui',
      body:
          'Aujourd’hui, échéance du dossier de ${dossier.personName} : $type.',
      date: dayAfterDue(0),
    ),
    if (dueDay == today)
      for (var i = 0; i < _lateIds.length; i++) late(i, dayAfterDue(i + 1)),
  ].where((reminder) => reminder.date.isAfter(now)).toList();
}
