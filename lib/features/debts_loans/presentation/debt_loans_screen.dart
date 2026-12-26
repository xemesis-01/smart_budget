import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/debt_loan_service.dart';
import 'debt_loan_filter.dart';
import 'debt_loan_form_screen.dart';
import 'debt_loan_detail_screen.dart';
import '../../../app/theme/app_palette.dart';

class DebtLoansScreen extends StatefulWidget {
  const DebtLoansScreen({super.key});

  @override
  State<DebtLoansScreen> createState() => _DebtLoansScreenState();
}

class _DebtLoansScreenState extends State<DebtLoansScreen>
    with SingleTickerProviderStateMixin {
  final DebtLoanService _service = DebtLoanService(appDatabase);
  late final TabController _tabs;
  late Future<void> _loading;
  List<DebtLoanRecord> _debts = [];
  List<DebtLoanRecord> _loans = [];
  final _searchController = TextEditingController();
  DebtLoanFilter _filter = DebtLoanFilter.active;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loading = _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    // A block body: setState must not receive the returned Future.
    setState(() {
      _loading = _load();
    });
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _service.getDossiers(type: 'debt'),
      _service.getDossiers(type: 'loan'),
    ]);
    if (!mounted) return;
    setState(() {
      _debts = results[0];
      _loans = results[1];
    });
  }

  String _money(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '${amount < 0 ? '-' : ''}${buffer.toString()} FCFA';
  }

  int _remaining(List<DebtLoanRecord> records) => records
      .where((record) => record.remainingAmount > 0)
      .fold<int>(0, (total, record) => total + record.remainingAmount);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: const Text(
          'Dettes et prêts',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: context.palette.background,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: () => _reload(),
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelColor: context.palette.infoText,
          unselectedLabelColor: context.palette.secondaryText,
          indicatorColor: context.palette.infoText,
          tabs: const [
            Tab(text: 'À rembourser'),
            Tab(text: 'À recevoir'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateForm,
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouveau dossier'),
      ),
      body: FutureBuilder<void>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              _debts.isEmpty && _loans.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, size: 40, color: context.palette.alert),
                    const SizedBox(height: 12),
                    const Text('Impossible de charger les dossiers.'),
                    TextButton(onPressed: () => _reload(), child: const Text('Réessayer')),
                  ],
                ),
              ),
            );
          }
          return TabBarView(
            controller: _tabs,
            children: [
              _dossierList(_debts, isDebt: true),
              _dossierList(_loans, isDebt: false),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DebtLoanFormScreen(
          initialType: _tabs.index == 0 ? 'debt' : 'loan',
        ),
      ),
    );
    if (created == true && mounted) {
      _reload();
    }
  }

  Widget _dossierList(List<DebtLoanRecord> records, {required bool isDebt}) {
    final activeCount = records.where((r) => r.remainingAmount > 0).length;
    final overdueCount = records.where((r) => r.isOverdue).length;
    final total = _remaining(records);
    final visible = filterDossiers(
      records,
      filter: _filter,
      query: _searchController.text,
    );

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDebt ? const Color(0xFF7F1D1D) : const Color(0xFF166534),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDebt ? 'Montant restant à rembourser' : 'Montant restant à recevoir',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  _money(total),
                  style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  '$activeCount dossier(s) actif(s) • $overdueCount en retard',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(
                isDebt ? 'Mes dettes' : 'Mes prêts accordés',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              )),
              Text('${visible.length} dossier(s)', style: TextStyle(color: context.palette.secondaryText, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          if (records.isEmpty)
            _emptyState(isDebt)
          else ...[
            _searchAndFilters(),
            const SizedBox(height: 14),
            if (visible.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Text(
                  'Aucun dossier ne correspond à cette recherche.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.palette.secondaryText),
                ),
              )
            else
              ...visible.map(_dossierCard),
          ],
        ],
      ),
    );
  }

  Widget _searchAndFilters() {
    return Column(
      children: [
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Rechercher une personne',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Effacer la recherche',
                    onPressed: () => setState(_searchController.clear),
                    icon: const Icon(Icons.close),
                  ),
            filled: true,
            fillColor: context.palette.surface,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.palette.border),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: DebtLoanFilter.values.map((filter) {
              final selected = _filter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(filter.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _filter = filter),
                  selectedColor: const Color(0xFF2563EB),
                  backgroundColor: context.palette.surface,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : context.palette.text,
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
      ],
    );
  }

  Widget _dossierCard(DebtLoanRecord record) {
    final status = record.isAbandoned
        ? 'Abandonné'
        : record.isCompleted
            ? 'Terminé'
            : record.isOverdue
                ? 'En retard'
                : 'En cours';
    final statusColor = record.isAbandoned
        ? context.palette.secondaryText
        : record.isCompleted
            ? context.palette.positive
            : record.isOverdue
                ? context.palette.alert
                : context.palette.accent;

    return Card(
      color: context.palette.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: context.palette.subtleBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DebtLoanDetailScreen(dossier: record),
            ),
          );
          if (mounted) _reload();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: context.palette.warningSurface,
                    child: Text(
                      record.personName.isEmpty ? '?' : record.personName[0].toUpperCase(),
                      style: TextStyle(color: context.palette.warningText, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(record.personName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(status, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Montant initial', style: TextStyle(color: context.palette.secondaryText, fontSize: 12)),
                  Text(_money(record.initialAmount), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Montant restant', style: TextStyle(color: context.palette.secondaryText, fontSize: 12)),
                  Text(_money(record.remainingAmount), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ],
              ),
              if (record.dueDate != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.event_outlined, size: 15, color: context.palette.secondaryText),
                    const SizedBox(width: 6),
                    Text('Échéance : ${_date(record.dueDate!)}', style: TextStyle(color: context.palette.secondaryText, fontSize: 12)),
                  ],
                ),
              ],
              if (record.description != null && record.description!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(record.description!, style: TextStyle(color: context.palette.secondaryText, fontSize: 12)),
              ],
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text('Voir le détail  ›',
                    style: TextStyle(color: context.palette.accent, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Widget _emptyState(bool isDebt) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.subtleBorder),
      ),
      child: Column(
        children: [
          Icon(isDebt ? Icons.receipt_long_outlined : Icons.handshake_outlined, size: 42, color: context.palette.mutedText),
          const SizedBox(height: 12),
          Text(
            isDebt ? 'Aucune dette enregistrée' : 'Aucun prêt accordé',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(
            isDebt
                ? 'Les sommes que tu dois rembourser apparaîtront ici.'
                : 'Les sommes que tu as prêtées apparaîtront ici.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.palette.secondaryText, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
