import '../../../core/database/services/debt_loan_service.dart';

enum DebtLoanFilter {
  active('Actifs', {'in_progress', 'overdue'}),
  inProgress('En cours', {'in_progress'}),
  overdue('En retard', {'overdue'}),
  archived('Archives', {'completed', 'abandoned'}),
  completed('Terminés', {'completed'}),
  abandoned('Abandonnés', {'abandoned'});

  const DebtLoanFilter(this.label, this.statuses);

  final String label;

  /// Values of [DebtLoanRecord.status] kept by this filter.
  final Set<String> statuses;
}

List<DebtLoanRecord> filterDossiers(
  List<DebtLoanRecord> records, {
  required DebtLoanFilter filter,
  String query = '',
}) {
  final search = _normalize(query);
  return records
      .where((record) =>
          filter.statuses.contains(record.status) &&
          _normalize(record.personName).contains(search))
      .toList();
}

/// Ignores case and accents, so « aissata » finds « Aïssata ».
String _normalize(String value) {
  const accents = {
    'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ã': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'î': 'i', 'ï': 'i', 'í': 'i',
    'ô': 'o', 'ö': 'o', 'ó': 'o',
    'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u',
    'ç': 'c', 'ñ': 'n', '’': "'",
  };
  return value
      .trim()
      .toLowerCase()
      .split('')
      .map((letter) => accents[letter] ?? letter)
      .join();
}
