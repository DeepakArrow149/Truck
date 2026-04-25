import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/utils/formatters.dart';
import '../../shared/widgets/labeled_row.dart';
import '../../shared/widgets/section_header.dart';
import 'aggregate_providers.dart';
import 'aggregate_repository.dart';
import 'aggregates.dart';

class MonthlySummaryScreen extends ConsumerStatefulWidget {
  const MonthlySummaryScreen({super.key});

  @override
  ConsumerState<MonthlySummaryScreen> createState() =>
      _MonthlySummaryScreenState();
}

class _MonthlySummaryScreenState extends ConsumerState<MonthlySummaryScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);

  @override
  Widget build(BuildContext context) {
    final DateRange range = DateRange.monthOf(_month);
    final summary = ref.watch(periodSummaryProvider(range));
    final categories = ref.watch(periodExpensesByCategoryProvider(range));
    final mileage = ref.watch(mileageTrendProvider(range));
    final trailing = ref.watch(
      trailingMonthlySummariesProvider(
        TrailingMonthsRequest(now: _month, months: 6),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly summary'),
        actions: [
          IconButton(
            tooltip: 'Previous month',
            icon: const Icon(Icons.chevron_left),
            onPressed: () => setState(() {
              _month = DateTime(_month.year, _month.month - 1, 1);
            }),
          ),
          IconButton(
            tooltip: 'Next month',
            icon: const Icon(Icons.chevron_right),
            onPressed: _canGoForward
                ? () => setState(() {
                      _month = DateTime(_month.year, _month.month + 1, 1);
                    })
                : null,
          ),
        ],
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              DateFormat('MMMM yyyy').format(_month),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          summary.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error: $e'),
            ),
            data: (s) => _SummaryCard(summary: s),
          ),
          const SectionHeader(title: 'Revenue vs expenses (last 6 months)'),
          trailing.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error: $e'),
            ),
            data: (list) => _RevenueExpenseBars(summaries: list),
          ),
          const SectionHeader(title: 'Fuel mileage trend'),
          mileage.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error: $e'),
            ),
            data: (points) => _MileageChart(points: points),
          ),
          const SectionHeader(title: 'Top expense categories'),
          categories.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error: $e'),
            ),
            data: (by) => _TopCategories(byCategory: by),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  bool get _canGoForward {
    final DateTime now = DateTime.now();
    final DateTime thisMonth = DateTime(now.year, now.month, 1);
    return _month.isBefore(thisMonth);
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});
  final PeriodSummary summary;

  @override
  Widget build(BuildContext context) {
    final bool profit = summary.netProfit >= 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LabeledRow(
              label: 'Trips',
              value: Formatters.integer(summary.tripCount),
            ),
            LabeledRow(
              label: 'Booking total',
              value: Formatters.currency(summary.bookingTotal),
              emphasize: true,
            ),
            LabeledRow(
              label: 'Fuel',
              value: '- ${Formatters.currency(summary.fuelTotal)}',
            ),
            LabeledRow(
              label: 'Other expenses',
              value: '- ${Formatters.currency(summary.expenseTotal)}',
            ),
            LabeledRow(
              label: 'Driver commission',
              value: '- ${Formatters.currency(summary.commissionTotal)}',
            ),
            const Divider(height: 24),
            LabeledRow(
              label: 'Net profit',
              value: Formatters.currency(summary.netProfit),
              emphasize: true,
              valueColor:
                  profit ? Colors.green.shade800 : Colors.red.shade700,
            ),
            const SizedBox(height: 4),
            LabeledRow(
              label: 'Distance',
              value: summary.distanceKm > 0
                  ? '${Formatters.integer(summary.distanceKm)} km'
                  : '—',
            ),
            LabeledRow(
              label: 'Avg mileage',
              value: summary.averageMileage != null
                  ? '${Formatters.number(summary.averageMileage!)} km / unit'
                  : '—',
            ),
          ],
        ),
      ),
    );
  }
}

class _RevenueExpenseBars extends StatelessWidget {
  const _RevenueExpenseBars({required this.summaries});
  final List<PeriodSummary> summaries;

  @override
  Widget build(BuildContext context) {
    if (summaries.isEmpty ||
        summaries.every((s) => s.bookingTotal == 0 && s.totalCosts == 0)) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text('Not enough data yet to show chart.'),
      );
    }

    // Chronological order: trailing list is newest-first, chart wants oldest-first.
    final List<PeriodSummary> ordered = summaries.reversed.toList();
    final double maxY = ordered
        .map((s) =>
            s.bookingTotal > s.totalCosts ? s.bookingTotal : s.totalCosts)
        .fold<double>(0, (m, v) => v > m ? v : m);

    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: SizedBox(
        height: 240,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: maxY == 0 ? 1 : maxY * 1.15,
            minY: 0,
            gridData: const FlGridData(show: true, drawVerticalLine: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, _) {
                    final int i = v.toInt();
                    if (i < 0 || i >= ordered.length) {
                      return const SizedBox.shrink();
                    }
                    final s = ordered[i];
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        DateFormat('MMM').format(s.range.start),
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  getTitlesWidget: (v, _) {
                    if (v == 0) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(
                        _compactCurrency(v),
                        style: const TextStyle(fontSize: 10),
                      ),
                    );
                  },
                ),
              ),
            ),
            barGroups: [
              for (int i = 0; i < ordered.length; i++)
                BarChartGroupData(
                  x: i,
                  barsSpace: 4,
                  barRods: [
                    BarChartRodData(
                      toY: ordered[i].bookingTotal,
                      color: scheme.primary,
                      width: 10,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                    BarChartRodData(
                      toY: ordered[i].totalCosts,
                      color: scheme.error,
                      width: 10,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _compactCurrency(double v) {
    if (v >= 10000000) return '₹${(v / 10000000).toStringAsFixed(1)}Cr';
    if (v >= 100000) return '₹${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '₹${(v / 1000).toStringAsFixed(1)}k';
    return '₹${v.toStringAsFixed(0)}';
  }
}

class _MileageChart extends StatelessWidget {
  const _MileageChart({required this.points});
  final List<MileagePoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          'Need at least 2 trips with odometer + fuel data to show trend.',
        ),
      );
    }

    final spots = <FlSpot>[
      for (int i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].mileage),
    ];
    final double minY = spots
        .map((e) => e.y)
        .reduce((a, b) => a < b ? a : b);
    final double maxY = spots
        .map((e) => e.y)
        .reduce((a, b) => a > b ? a : b);

    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: SizedBox(
        height: 200,
        child: LineChart(
          LineChartData(
            minY: (minY - 1).clamp(0, double.infinity),
            maxY: maxY + 1,
            gridData: const FlGridData(show: true, drawVerticalLine: false),
            borderData: FlBorderData(show: false),
            titlesData: const FlTitlesData(
              topTitles:
                  AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles:
                  AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: 2,
                ),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: scheme.primary,
                barWidth: 2.5,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  color: scheme.primary.withOpacity(0.15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopCategories extends StatelessWidget {
  const _TopCategories({required this.byCategory});
  final Map<String, double> byCategory;

  @override
  Widget build(BuildContext context) {
    if (byCategory.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text('No expenses recorded in this month.'),
      );
    }
    final entries = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final double total = entries.fold<double>(0, (s, e) => s + e.value);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(e.key)),
                        Text(
                          Formatters.currency(e.value),
                          style:
                              const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        minHeight: 6,
                        value: total == 0 ? 0 : e.value / total,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
