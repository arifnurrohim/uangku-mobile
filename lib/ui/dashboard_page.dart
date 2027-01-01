import 'package:flutter/material.dart' hide Text;
import '../core/app_text.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/vehicles.dart';
import '../core/theme.dart';
import '../models.dart';
import '../state/app_state.dart';
import 'transaction_form_page.dart';
import 'widgets.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  String? _month;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final month = _month ??= currentPeriod(state.fiscalStartDay);
    return FutureBuilder<PeriodSummary>(
      future: state.summary(month),
      builder: (context, snapshot) {
        final summary = snapshot.data;
        return RefreshIndicator(
          onRefresh: () => state.syncNow(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              MonthSelector(
                month: month,
                fiscalStartDay: state.fiscalStartDay,
                onPrevious: () => setState(() => _month = _shiftMonth(month, -1)),
                onNext: () => setState(() => _month = _shiftMonth(month, 1)),
              ),
              const SizedBox(height: 8),
              if (state.errorMessage != null) ...[
                ErrorBanner(message: state.errorMessage!, onDismiss: state.clearError),
                const SizedBox(height: 12),
              ],
              if (summary == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                _BalanceCard(summary: summary),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: 'Pemasukan',
                        amount: summary.income,
                        icon: Icons.south_west_rounded,
                        color: successColor(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MiniStat(
                        label: 'Pengeluaran',
                        amount: summary.expense,
                        icon: Icons.north_east_rounded,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (state.budgetEnabled) ...[
                  _BudgetCard(summary: summary),
                  const SizedBox(height: 12),
                ],
                _WeekCard(summary: summary),
                const SizedBox(height: 20),
                SectionHeader(title: 'Kategori bulan ini'),
                const SizedBox(height: 8),
                if (summary.categories.isEmpty)
                  const SurfaceCard(
                    child: EmptyState(
                      icon: Icons.donut_large_rounded,
                      title: 'Belum ada pengeluaran',
                      message: 'Catat transaksi pertama untuk melihat ringkasan kategori.',
                    ),
                  )
                else
                  SurfaceCard(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                    child: Column(
                      children: [
                        for (final item in summary.categories.take(5))
                          _CategoryLine(
                            progress: item,
                            showBudget: state.budgetEnabled,
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                SectionHeader(title: 'Transaksi terbaru'),
                const SizedBox(height: 8),
                if (summary.recent.isEmpty)
                  const SurfaceCard(
                    child: EmptyState(
                      icon: Icons.receipt_long_rounded,
                      title: 'Belum ada transaksi',
                      message: 'Tekan tombol + untuk mencatat transaksi.',
                    ),
                  )
                else
                  SurfaceCard(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Column(
                      children: [
                        for (final tx in summary.recent)
                          _RecentRow(
                            tx: tx,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => TransactionFormPage(existing: tx),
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

  String _shiftMonth(String month, int delta) {
    final parts = month.split('-');
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]) + delta, 1);
    return monthKey(date);
  }
}

class _BalanceCard extends StatelessWidget {
  final PeriodSummary summary;

  const _BalanceCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primary, Color.lerp(scheme.primary, Colors.black, 0.22)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sisa saldo',
            style: TextStyle(
              color: scheme.onPrimary.withValues(alpha: 0.75),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            rupiah(summary.balance),
            style: TextStyle(
              color: scheme.onPrimary,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _BalanceLine(
                  label: 'Masuk',
                  value: summary.income,
                  icon: Icons.arrow_downward_rounded,
                ),
              ),
              Container(
                width: 1,
                height: 34,
                color: scheme.onPrimary.withValues(alpha: 0.18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _BalanceLine(
                  label: 'Keluar',
                  value: summary.expense,
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceLine extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _BalanceLine({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onPrimary;
    return Row(
      children: [
        Icon(icon, size: 18, color: color.withValues(alpha: 0.72)),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: color.withValues(alpha: 0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                rupiah(value),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final int amount;
  final IconData icon;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    rupiah(amount),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final PeriodSummary summary;

  const _BudgetCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = summary.budgetTotal;
    final spent = summary.budgetSpent;
    final ratio = total > 0 ? spent / total : 0.0;
    final color = ratio > 1
        ? theme.colorScheme.error
        : (ratio >= 0.8 ? warningColor(context) : successColor(context));

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Anggaran bulan ini',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                total > 0 ? '${(ratio * 100).round()}%' : 'Belum diatur',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ProgressLine(value: ratio, color: color, height: 10),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Terpakai ${rupiah(spent)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                total > 0 ? 'dari ${rupiah(total)}' : 'Atur di menu Anggaran',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  final PeriodSummary summary;

  const _WeekCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxValue = summary.week.fold<int>(0, (max, day) => day.total > max ? day.total : max);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pengeluaran 7 hari terakhir',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                rupiah(summary.week.fold<int>(0, (sum, day) => sum + day.total)),
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 92,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in summary.week) ...[
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Container(
                            height: maxValue == 0
                                ? 4
                                : (14 + (64 * day.total / maxValue)).clamp(4, 78),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: day.total == 0 ? 0.16 : 0.78,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          day.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryLine extends StatelessWidget {
  final CategoryProgress progress;
  final bool showBudget;

  const _CategoryLine({required this.progress, required this.showBudget});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = colorForToken(context, progress.category.color);
    final ratio = progress.budget > 0 ? progress.spent / progress.budget : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          CategoryAvatar(category: progress.category, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  progress.category.name,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (showBudget && progress.budget > 0) ...[
                  const SizedBox(height: 6),
                  ProgressLine(value: ratio, color: ratio > 1 ? theme.colorScheme.error : color, height: 6),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                rupiah(progress.spent),
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (showBudget && progress.budget > 0)
                Text(
                  'dari ${rupiah(progress.budget)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  final TransactionRecord tx;
  final VoidCallback onTap;

  const _RecentRow({required this.tx, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListRow(
      onTap: onTap,
      leading: CategoryAvatar(
        icon: tx.vehicleLocalId == null
            ? tx.icon
            : (tx.vehicleExpenseType == 'fuel' ? 'local_gas_station' : 'build'),
        color: tx.vehicleLocalId == null ? tx.color : 'primary',
        size: 40,
        category: CategoryRecord(
          localId: tx.categoryLocalId ?? '',
          name: tx.categoryName,
          icon: tx.icon,
          color: tx.color,
        ),
      ),
      title: tx.note.isEmpty ? tx.categoryName : tx.note,
      subtitle: '${dateLabel(tx.date)} · ${formatTime(tx.time)}'
          '${tx.vehicleName.isEmpty ? '' : ' · ${vehicleExpenseLabel(tx.vehicleExpenseType)} · ${tx.vehicleName}'}',
      trailing: MoneyText(
        amount: tx.amount,
        signed: true,
        income: tx.isIncome,
        style: theme.textTheme.bodyMedium,
      ),
    );
  }
}
