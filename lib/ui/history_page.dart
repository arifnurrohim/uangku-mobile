import 'package:flutter/material.dart' hide Text;

import '../core/app_text.dart';
import '../core/i18n.dart';

import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/vehicles.dart';
import '../models.dart';
import '../state/app_state.dart';
import 'transaction_form_page.dart';
import 'widgets.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _search = TextEditingController();
  String? _month;
  String _type = 'all';
  String _category = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final month = _month ??= currentPeriod(state.fiscalStartDay);
    final searching = _search.text.trim().isNotEmpty;
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([state.transactions(), state.categories()]),
      builder: (context, snapshot) {
        final transactions =
            (snapshot.data?[0] as List<TransactionRecord>?) ?? const [];
        final categories =
            (snapshot.data?[1] as List<CategoryRecord>?) ?? const [];
        final bounds = periodBounds(month, state.fiscalStartDay);
        final filtered = _filter(transactions, bounds, ignorePeriod: searching);
        final grouped = <String, List<TransactionRecord>>{};
        for (final tx in filtered) {
          grouped.putIfAbsent(tx.date, () => []).add(tx);
        }
        final income = filtered
            .where((tx) => tx.isIncome)
            .fold<int>(0, (s, tx) => s + tx.amount);
        final expense = filtered
            .where((tx) => !tx.isIncome)
            .fold<int>(0, (s, tx) => s + tx.amount);

        return RefreshIndicator(
          onRefresh: () => state.syncNow(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              if (!searching)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MonthSelector(
                    month: month,
                    fiscalStartDay: state.fiscalStartDay,
                    onPrevious: () =>
                        setState(() => _month = _shiftMonth(month, -1)),
                    onNext: () => setState(() => _month = _shiftMonth(month, 1)),
                  ),
                )
              else
                const SizedBox.shrink(),
              TextField(
                key: const ValueKey('history-search'),
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: tr('Cari catatan atau kategori'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              if (searching) ...[
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Icon(Icons.public_rounded, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Mencari di semua periode',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final item in const [
                      ('all', 'Semua'),
                      ('expense', 'Pengeluaran'),
                      ('income', 'Pemasukan'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(item.$2),
                          selected: _type == item.$1,
                          onSelected: (_) => setState(() => _type = item.$1),
                        ),
                      ),
                    const SizedBox(width: 4),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _category,
                        borderRadius: BorderRadius.circular(14),
                        items: [
                          const DropdownMenuItem(
                            value: 'all',
                            child: Text('Semua kategori'),
                          ),
                          for (final category in categories)
                            DropdownMenuItem(
                              value: category.localId,
                              child: Text(category.name),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _category = value ?? 'all'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SummaryValue(label: 'Pemasukan', value: income),
                    ),
                    Expanded(
                      child: _SummaryValue(
                        label: 'Pengeluaran',
                        value: expense,
                      ),
                    ),
                    Expanded(
                      child: _SummaryValue(
                        label: 'Transaksi',
                        value: filtered.length,
                        isCount: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filtered.isEmpty)
                SurfaceCard(
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Tidak ada transaksi',
                    message: searching
                        ? 'Coba ubah kata kunci atau filter kategori.'
                        : 'Coba ubah periode, filter, atau kata pencarian.',
                  ),
                )
              else
                for (final entry in grouped.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            dateLabel(entry.key),
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Text(
                          rupiah(
                            entry.value.fold<int>(
                              0,
                              (sum, tx) =>
                                  sum + (tx.isIncome ? tx.amount : -tx.amount),
                            ),
                          ),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  SurfaceCard(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                    child: Column(
                      children: [
                        for (final tx in entry.value)
                          Dismissible(
                            key: ValueKey(tx.localId),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .errorContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onErrorContainer,
                              ),
                            ),
                            confirmDismiss: (_) => _confirmDelete(tx),
                            onDismissed: (_) => state.deleteTransaction(tx),
                            child: ListRow(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TransactionFormPage(existing: tx),
                                ),
                              ),
                              leading: CategoryAvatar(
                                icon: tx.vehicleLocalId == null
                                    ? tx.icon
                                    : (tx.vehicleExpenseType == 'fuel'
                                          ? 'local_gas_station'
                                          : 'build'),
                                color: tx.vehicleLocalId == null
                                    ? tx.color
                                    : 'primary',
                                size: 40,
                              ),
                              title: tx.note.isEmpty
                                  ? tx.categoryName
                                  : tx.note,
                              subtitle:
                                  '${tx.categoryName} · ${formatTime(tx.time).isEmpty ? tr('Tanpa jam') : formatTime(tx.time)}'
                                  '${tx.vehicleName.isEmpty ? '' : ' · ${vehicleExpenseLabel(tx.vehicleExpenseType)} · ${tx.vehicleName}'}',
                              trailing: MoneyText(
                                amount: tx.amount,
                                signed: true,
                                income: tx.isIncome,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
            ],
          ),
        );
      },
    );
  }

  List<TransactionRecord> _filter(
    List<TransactionRecord> transactions,
    PeriodBounds bounds, {
    bool ignorePeriod = false,
  }) {
    final query = _search.text.trim().toLowerCase();
    return transactions.where((tx) {
      if (!ignorePeriod &&
          (tx.date.compareTo(bounds.startString) < 0 ||
              tx.date.compareTo(bounds.endString) > 0)) {
        return false;
      }
      if (_type != 'all' && tx.type != _type) return false;
      if (_category != 'all' && tx.categoryLocalId != _category) return false;
      if (query.isNotEmpty) {
        final haystack = '${tx.note} ${tx.categoryName}'.toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
  }

  Future<bool> _confirmDelete(TransactionRecord tx) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text(
          '${tx.note.isEmpty ? tx.categoryName : tx.note} • ${rupiah(tx.amount)} akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  String _shiftMonth(String month, int delta) {
    final parts = month.split('-');
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]) + delta, 1);
    return monthKey(date);
  }
}

class _SummaryValue extends StatelessWidget {
  final String label;
  final int value;
  final bool isCount;

  const _SummaryValue({
    required this.label,
    required this.value,
    this.isCount = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            isCount ? '$value' : rupiah(value),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
