import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import '../core/app_text.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models.dart';
import '../state/app_state.dart';
import 'widgets.dart';

class ChartPage extends StatefulWidget {
  const ChartPage({super.key});

  @override
  State<ChartPage> createState() => _ChartPageState();
}

class _ChartPageState extends State<ChartPage> {
  String? _month;
  int _count = 6;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final month = _month ??= currentPeriod(state.fiscalStartDay);
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        state.monthlyStats(endMonth: month, count: _count),
        state.categoryTotals(month),
        state.categories(),
      ]),
      builder: (context, snapshot) {
        final stats = (snapshot.data?[0] as List<MonthlyStat>?) ?? const [];
        final totals = (snapshot.data?[1] as Map<String, int>?) ?? const {};
        final categories = (snapshot.data?[2] as List<CategoryRecord>?) ?? const [];
        final byId = {for (final category in categories) category.localId: category};
        final rows = totals.entries
            .where((entry) => byId.containsKey(entry.key) && entry.value > 0)
            .toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final totalExpense = rows.fold<int>(0, (sum, entry) => sum + entry.value);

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
              Row(
                children: [
                  const Spacer(),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 6, label: Text('6 bulan')),
                      ButtonSegment(value: 12, label: Text('12 bulan')),
                    ],
                    selected: {_count},
                    onSelectionChanged: (value) => setState(() => _count = value.first),
                    showSelectedIcon: false,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pemasukan vs pengeluaran',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Center(child: CircularProgressIndicator())
                    else
                      _MonthlyBars(stats: stats),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _LegendDot(color: successColor(context), label: 'Pemasukan'),
                        const SizedBox(width: 16),
                        _LegendDot(
                          color: Theme.of(context).colorScheme.error,
                          label: 'Pengeluaran',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Proporsi pengeluaran',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    if (totalExpense == 0)
                      const EmptyState(
                        icon: Icons.pie_chart_outline_rounded,
                        title: 'Belum ada data',
                        message: 'Grafik kategori muncul setelah ada pengeluaran.',
                      )
                    else ...[
                      Row(
                        children: [
                          SizedBox(
                            width: 140,
                            height: 140,
                            child: CustomPaint(
                              painter: _DonutPainter(
                                values: [
                                  for (final entry in rows) entry.value.toDouble(),
                                ],
                                colors: [
                                  for (var i = 0; i < rows.length; i++)
                                    _palette(context, i),
                                ],
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Total',
                                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        rupiah(totalExpense),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              children: [
                                for (var i = 0; i < rows.take(5).length; i++)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: _palette(context, i),
                                            borderRadius: BorderRadius.circular(3),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            byId[rows[i].key]?.name ?? '',
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ),
                                        Text(
                                          '${(rows[i].value / totalExpense * 100).round()}%',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      for (var i = 0; i < rows.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              CategoryAvatar(
                                category: byId[rows[i].key],
                                size: 34,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  byId[rows[i].key]?.name ?? '',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                              Text(
                                rupiah(rows[i].value),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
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
      },
    );
  }

  Color _palette(BuildContext context, int index) {
    final scheme = Theme.of(context).colorScheme;
    final palette = [
      scheme.primary,
      scheme.tertiary,
      successColor(context),
      warningColor(context),
      scheme.error,
      const Color(0xFF7A5AF8),
      const Color(0xFF0E9AA7),
      const Color(0xFFC2410C),
    ];
    return palette[index % palette.length];
  }

  String _shiftMonth(String month, int delta) {
    final parts = month.split('-');
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]) + delta, 1);
    return monthKey(date);
  }
}

class _MonthlyBars extends StatelessWidget {
  final List<MonthlyStat> stats;

  const _MonthlyBars({required this.stats});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxValue = stats.fold<int>(
      0,
      (max, item) => math.max(max, math.max(item.income, item.expense)),
    );
    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final item in stats) ...[
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Container(
                            height: maxValue == 0
                                ? 3
                                : math.max(3, 130 * item.income / maxValue),
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: successColor(context).withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: maxValue == 0
                                ? 3
                                : math.max(3, 130 * item.expense / maxValue),
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.error.withValues(alpha: 0.82),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.label,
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
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;

  const _DonutPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0) return;
    final rect = Rect.fromLTWH(10, 10, size.width - 20, size.height - 20);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.butt;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      paint.color = colors[i];
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}
