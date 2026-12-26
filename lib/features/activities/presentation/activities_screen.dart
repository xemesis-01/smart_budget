import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/transaction_service.dart';
import '../../../app/theme/app_palette.dart';

class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  final _transactionService = TransactionService(appDatabase);
  final TextEditingController searchController = TextEditingController();

  String selectedFilter = 'Toutes';
  String selectedPeriod = 'Ce mois-ci';
  DateTimeRange? _customDateRange;
  bool isSearching = false;

  final List<String> filters = [
    'Toutes',
    'Dépenses',
    'Entrées',
    'Transferts',
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String _formatAmount(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  bool _isIncome(Transaction transaction) => transaction.type == 'income';

  bool _isExpense(Transaction transaction) => transaction.type == 'expense';

  bool _isTransfer(Transaction transaction) =>
      transaction.type.contains('transfer');

  Future<void> _selectCustomPeriod() async {
    final now = DateTime.now();
    final initialRange = _customDateRange ??
        DateTimeRange(
          start: DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 6)),
          end: DateTime(now.year, now.month, now.day),
        );

    final selectedRange = await showDateRangePicker(
      context: context,
      initialDateRange: initialRange,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Choisir une période',
      cancelText: 'Annuler',
      confirmText: 'Valider',
      saveText: 'Valider',
    );

    if (selectedRange != null && mounted) {
      setState(() {
        _customDateRange = selectedRange;
        selectedPeriod = 'Personnalisée';
      });
    }
  }

  bool _matchesPeriod(Transaction transaction) {
    final now = DateTime.now();
    final date = transaction.date;

    switch (selectedPeriod) {
      case 'Aujourd’hui':
        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      case 'Cette semaine':
        final start = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: now.weekday - 1));
        return !date.isBefore(start);
      case 'Ce mois-ci':
        return date.year == now.year && date.month == now.month;
      case 'Personnalisée':
        if (_customDateRange == null) return true;
        final start = DateTime(
          _customDateRange!.start.year,
          _customDateRange!.start.month,
          _customDateRange!.start.day,
        );
        final endExclusive = DateTime(
          _customDateRange!.end.year,
          _customDateRange!.end.month,
          _customDateRange!.end.day,
        ).add(const Duration(days: 1));
        return !date.isBefore(start) && date.isBefore(endExclusive);
      default:
        return true;
    }
  }

  List<Transaction> _filteredTransactions(List<Transaction> transactions) {
    final query = searchController.text.trim().toLowerCase();

    return transactions.where((transaction) {
      final matchesFilter = switch (selectedFilter) {
        'Dépenses' => _isExpense(transaction),
        'Entrées' => _isIncome(transaction),
        'Transferts' => _isTransfer(transaction),
        _ => true,
      };
      final description = (transaction.description ?? '').toLowerCase();
      final matchesSearch = query.isEmpty ||
          description.contains(query) ||
          transaction.amount.toString().contains(query);
      return matchesFilter &&
          matchesSearch &&
          _matchesPeriod(transaction);
    }).toList();
  }

  Future<void> _showDetails(Transaction transaction) async {
    final wallet = await (appDatabase.select(appDatabase.wallets)
          ..where((item) => item.id.equals(transaction.walletId)))
        .getSingleOrNull();
    if (!mounted) return;
    final isIncome = _isIncome(transaction);
    final isExpense = _isExpense(transaction);
    final title = (transaction.description ?? '').trim().isNotEmpty
        ? transaction.description!.trim()
        : isIncome
            ? 'Entrée d’argent'
            : isExpense
                ? 'Dépense'
                : 'Opération';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => ActivityDetailsSheet(
        title: title,
        category: isIncome
            ? 'Entrée'
            : isExpense
                ? 'Dépense'
                : transaction.type,
        date: _formatDate(transaction.date),
        amount: _formatAmount(transaction.amount),
        isIncome: isIncome,
        walletName: wallet?.name ?? 'Portefeuille introuvable',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: isSearching
            ? TextField(
                controller: searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Rechercher une opération...',
                  border: InputBorder.none,
                ),
              )
            : const Text('Activités'),
        actions: [
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                isSearching = !isSearching;
                if (!isSearching) searchController.clear();
              });
            },
          ),
        ],
      ),
      body: StreamBuilder<List<Transaction>>(
        stream: _transactionService.watchTransactions(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger les transactions.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final transactions = snapshot.data!;
          final now = DateTime.now();
          final thisMonth = transactions.where((transaction) =>
              transaction.date.year == now.year &&
              transaction.date.month == now.month);
          final incomeTotal = thisMonth
              .where(_isIncome)
              .fold<int>(0, (total, item) => total + item.amount);
          final expenseTotal = thisMonth
              .where(_isExpense)
              .fold<int>(0, (total, item) => total + item.amount);
          final visibleTransactions = _filteredTransactions(transactions);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _ActivitySummaryCard(
                        title: 'Entrées',
                        amount: '${_formatAmount(incomeTotal)} FCFA',
                        icon: Icons.trending_up,
                        color: context.palette.positive,
                        background: context.palette.positiveSurface,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActivitySummaryCard(
                        title: 'Dépenses',
                        amount: '${_formatAmount(expenseTotal)} FCFA',
                        icon: Icons.trending_down,
                        color: context.palette.alert,
                        background: context.palette.alertSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: filters.map((filter) {
                      final selected = selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => selectedFilter = filter),
                          selectedColor: const Color(0xFF2563EB),
                          backgroundColor: context.palette.surface,
                          labelStyle: TextStyle(
                            color: selected
                                ? Colors.white
                                : context.palette.text,
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide(
                            color: selected
                                ? context.palette.accent
                                : context.palette.border,
                          ),
                          showCheckmark: false,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      'Aujourd’hui',
                      'Cette semaine',
                      'Ce mois-ci',
                      'Personnalisée',
                    ].map((period) {
                      final selected = selectedPeriod == period;
                      final chipLabel = period == 'Personnalisée' &&
                              selected &&
                              _customDateRange != null
                          ? '${_formatDate(_customDateRange!.start)} - ${_formatDate(_customDateRange!.end)}'
                          : period;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(chipLabel),
                          selected: selected,
                          onSelected: (_) {
                            if (period == 'Personnalisée') {
                              _selectCustomPeriod();
                            } else {
                              setState(() => selectedPeriod = period);
                            }
                          },
                          selectedColor: context.palette.infoSurface,
                          backgroundColor: context.palette.surface,
                          labelStyle: TextStyle(
                            color: selected
                                ? context.palette.infoText
                                : context.palette.secondaryText,
                            fontWeight: FontWeight.w500,
                          ),
                          side: BorderSide(
                            color: selected
                                ? context.palette.accent
                                : context.palette.border,
                          ),
                          showCheckmark: false,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Historique des transactions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: context.palette.text,
                  ),
                ),
                const SizedBox(height: 16),
                if (visibleTransactions.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 32,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 42,
                          color: context.palette.mutedText,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Aucune transaction',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: context.palette.text,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Vos opérations apparaîtront ici.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.palette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...visibleTransactions.map((transaction) {
                    final isIncome = _isIncome(transaction);
                    final isExpense = _isExpense(transaction);
                    final title =
                        (transaction.description ?? '').trim().isNotEmpty
                            ? transaction.description!.trim()
                            : isIncome
                                ? 'Entrée d’argent'
                                : isExpense
                                    ? 'Dépense'
                                    : 'Opération';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ActivityTransactionTile(
                        icon: isIncome
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        title: title,
                        category: isIncome
                            ? 'Entrée'
                            : isExpense
                                ? 'Dépense'
                                : transaction.type,
                        date: _formatDate(transaction.date),
                        amount: _formatAmount(transaction.amount),
                        isIncome: isIncome,
                        onTap: () => _showDetails(transaction),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ActivitySummaryCard extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color color;
  final Color background;

  const _ActivitySummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            amount,
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class ActivityTransactionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String category;
  final String date;
  final String amount;
  final bool isIncome;
  final VoidCallback onTap;

  const ActivityTransactionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.isIncome,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isIncome
        ? context.palette.positive
        : context.palette.alert;

    return Material(
      color: context.palette.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.palette.border),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.palette.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      date,
                      style: TextStyle(
                        fontSize: 11,
                        color: context.palette.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${isIncome ? '+' : '-'}$amount FCFA',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActivityDetailsSheet extends StatelessWidget {
  final String title;
  final String category;
  final String date;
  final String amount;
  final bool isIncome;
  final String walletName;

  const ActivityDetailsSheet({
    super.key,
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.isIncome,
    required this.walletName,
  });

  @override
  Widget build(BuildContext context) {
    final color = isIncome
        ? context.palette.positive
        : context.palette.alert;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Détails de la transaction',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: context.palette.text,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Center(
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      isIncome
                          ? Icons.account_balance_wallet_outlined
                          : Icons.shopping_bag_outlined,
                      color: color,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${isIncome ? '+' : '-'}$amount FCFA',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Divider(),
            _DetailRow(label: 'Catégorie', value: category),
            _DetailRow(label: 'Date', value: date),
            _DetailRow(label: 'Portefeuille', value: walletName),
            _DetailRow(
              label: 'Type',
              value: isIncome ? 'Entrée' : 'Dépense',
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.palette.secondaryText,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: context.palette.text,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
