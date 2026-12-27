import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_palette.dart';
import '../../core/database/app_database.dart';
import '../../core/database/services/transaction_service.dart';
import '../../shared/widgets/transaction_tile.dart';
import 'widgets/activity_summary_card.dart';
import '../../core/utils/money_format.dart';
import '../../core/utils/date_format.dart';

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
                      child: ActivitySummaryCard(
                        title: 'Entrées',
                        amount: formatFcfa(incomeTotal),
                        icon: Icons.trending_up,
                        color: context.palette.positive,
                        background: context.palette.positiveSurface,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ActivitySummaryCard(
                        title: 'Dépenses',
                        amount: formatFcfa(expenseTotal),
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
                          ? '${formatDate(_customDateRange!.start)} - ${formatDate(_customDateRange!.end)}'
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
                  ...visibleTransactions.map(
                    (item) => TransactionTile(transaction: item),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
