/// Reads an amount typed as « 12 500 »; null when it is not above 0.
int? parseAmount(String text) {
  final amount = int.tryParse(text.replaceAll(RegExp(r'\s'), ''));
  return amount == null || amount <= 0 ? null : amount;
}
