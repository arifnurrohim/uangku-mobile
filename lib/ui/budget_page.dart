import 'package:flutter/material.dart' hide Text;

import '../core/app_text.dart';
import '../core/i18n.dart';

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models.dart';
import '../state/app_state.dart';
import 'amount_calculator.dart';
import 'widgets.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  String? _month;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final month = _month ??= currentPeriod(state.fiscalStartDay);
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([state.categories(), state.summary(month)]),
      builder: (context, snapshot) {
        final categories =
            (snapshot.data?[0] as List<CategoryRecord>?) ?? const [];
        final summary = snapshot.data?[1] as PeriodSummary?;
        final progress = <String, CategoryProgress>{
          for (final item in summary?.categories ?? const <CategoryProgress>[])
            item.category.localId: item,
        };
        return RefreshIndicator(
          onRefresh: () => state.syncNow(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              MonthSelector(
                month: month,
                fiscalStartDay: state.fiscalStartDay,
                onPrevious: () =>
                    setState(() => _month = _shiftMonth(month, -1)),
                onNext: () => setState(() => _month = _shiftMonth(month, 1)),
              ),
              const SizedBox(height: 8),
              if (summary != null)
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Total anggaran',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            rupiah(summary.budgetTotal),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ProgressLine(
                        value: summary.budgetTotal > 0
                            ? summary.budgetSpent / summary.budgetTotal
                            : 0,
                        color:
                            summary.budgetTotal > 0 &&
                                summary.budgetSpent > summary.budgetTotal
                            ? Theme.of(context).colorScheme.error
                            : successColor(context),
                        height: 10,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Terpakai ${rupiah(summary.budgetSpent)} dari ${rupiah(summary.budgetTotal)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              const SectionHeader(title: 'Anggaran per kategori'),
              const SizedBox(height: 8),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (categories.isEmpty)
                const SurfaceCard(
                  child: EmptyState(
                    icon: Icons.category_outlined,
                    title: 'Belum ada kategori',
                    message: 'Tambahkan kategori terlebih dahulu di menu Pengaturan.',
                  ),
                )
              else
                SurfaceCard(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  child: Column(
                    children: [
                      for (final category in categories)
                        _BudgetRow(
                          category: category,
                          progress: progress[category.localId],
                          onTap: () => _editBudget(
                            category,
                            progress[category.localId] ??
                                CategoryProgress(
                                  category: category,
                                  spent: 0,
                                  budget: 0,
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editBudget(
    CategoryRecord category,
    CategoryProgress progress,
  ) async {
    final month =
        _month ?? currentPeriod(context.read<AppState>().fiscalStartDay);
    final controller = TextEditingController(
      text: progress.budget > 0 ? progress.budget.toString() : '',
    );
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: tr('Batas anggaran'),
                prefixText: 'Rp ',
                suffixIcon: amountCalculatorButton(context, controller),
                helperText: tr('Isi 0 untuk menghapus anggaran.'),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final amount in const [500000, 1000000, 2000000, 5000000])
                  ActionChip(
                    label: Text(rupiah(amount)),
                    onPressed: () {
                      controller.text = amount.toString();
                      controller.selection = TextSelection.collapsed(
                        offset: controller.text.length,
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              int.tryParse(controller.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
                  0,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    await context.read<AppState>().setBudget(
      category: category,
      month: month,
      amount: result,
    );
  }

  String _shiftMonth(String month, int delta) {
    final parts = month.split('-');
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]) + delta, 1);
    return monthKey(date);
  }
}

class _BudgetRow extends StatelessWidget {
  final CategoryRecord category;
  final CategoryProgress? progress;
  final VoidCallback onTap;

  const _BudgetRow({
    required this.category,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spent = progress?.spent ?? 0;
    final budget = progress?.budget ?? 0;
    final ratio = budget > 0 ? spent / budget : 0.0;
    final color = budget == 0
        ? theme.colorScheme.onSurfaceVariant
        : (ratio > 1
              ? theme.colorScheme.error
              : colorForToken(context, category.color));

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            CategoryAvatar(category: category, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    budget == 0
                        ? 'Belum diatur · terpakai ${rupiah(spent)}'
                        : 'Terpakai ${rupiah(spent)} dari ${rupiah(budget)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (budget > 0) ...[
                    const SizedBox(height: 6),
                    ProgressLine(value: ratio, color: color, height: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.edit_outlined,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
