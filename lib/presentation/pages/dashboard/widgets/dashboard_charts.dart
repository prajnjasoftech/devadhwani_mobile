import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../config/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/dashboard_stats_model.dart';

/// How long the charts take to grow into place.
const Duration _chartAnimation = Duration(milliseconds: 600);

/// A titled card, like the web dashboard's chart cards.
class ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const ChartCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.subtitle1),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(subtitle!, style: AppTextStyles.caption),
              ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _NoChartData extends StatelessWidget {
  final String message;

  const _NoChartData(this.message);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.insights_outlined,
              color: AppColors.textHint,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(message, style: AppTextStyles.caption),
          ],
        ),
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
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppTextStyles.body2.copyWith(fontSize: 12)),
      ],
    );
  }
}

/// Daily income and expense as two smooth lines with a soft fill, as on the
/// web dashboard.
class IncomeExpenseTrendChart extends StatelessWidget {
  final DashboardCharts charts;

  const IncomeExpenseTrendChart({super.key, required this.charts});

  // Same green and red as the web dashboard's trend chart.
  static const Color _incomeColor = Color(0xFF10B981);
  static const Color _expenseColor = Color(0xFFEF4444);

  @override
  Widget build(BuildContext context) {
    if (!charts.hasTrend) {
      return const _NoChartData('Not enough days in this period for a trend');
    }

    final count = charts.dates.length;
    final income = charts.dailyIncome;
    final expense = charts.dailyExpense;
    final maxValue = [...income, ...expense].fold<double>(0, math.max);
    final maxY = _niceCeiling(maxValue);
    final labelEvery = math.max(1, (count / 6).ceil());

    List<FlSpot> spots(List<double> values) => [
          for (var i = 0; i < count && i < values.length; i++)
            FlSpot(i.toDouble(), values[i]),
        ];

    LineChartBarData line(List<double> values, Color color) {
      return LineChartBarData(
        spots: spots(values),
        isCurved: true,
        preventCurveOverShooting: true,
        color: color,
        barWidth: 2.5,
        isStrokeCapRound: true,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(
          show: true,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)],
          ),
        ),
      );
    }

    return Column(
      children: [
        const Row(
          children: [
            _LegendDot(color: _incomeColor, label: 'Income'),
            SizedBox(width: 16),
            _LegendDot(color: _expenseColor, label: 'Expense'),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: LineChart(
            duration: _chartAnimation,
            curve: Curves.easeOutCubic,
            LineChartData(
              minX: 0,
              maxX: (count - 1).toDouble(),
              minY: 0,
              maxY: maxY,
              lineBarsData: [
                line(income, _incomeColor),
                line(expense, _expenseColor),
              ],
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (_) => const FlLine(
                  color: AppColors.border,
                  strokeWidth: 1,
                  dashArray: [4, 4],
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    interval: maxY / 4,
                    getTitlesWidget: (value, meta) {
                      if (value == meta.max && value != 0) {
                        // Keep the top label from crowding the legend.
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          _compactAmount(value),
                          style: AppTextStyles.caption.copyWith(fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    interval: 1,
                    getTitlesWidget: (value, meta) {
                      final i = value.round();
                      if (value != i.toDouble() ||
                          i < 0 ||
                          i >= count ||
                          i % labelEvery != 0) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          '${charts.dates[i].day}',
                          style: AppTextStyles.caption.copyWith(fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => AppColors.textPrimary,
                  tooltipBorderRadius: BorderRadius.circular(8),
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipItems: (touched) {
                    return touched.map((spot) {
                      final isIncome = spot.barIndex == 0;
                      final date =
                          Formatters.dayMonth(charts.dates[spot.x.round()]);
                      return LineTooltipItem(
                        '${isIncome ? date : ''}${isIncome ? '\n' : ''}'
                        '${isIncome ? 'Income' : 'Expense'}: '
                        '${Formatters.currency(spot.y)}',
                        TextStyle(
                          color: isIncome
                              ? const Color(0xFF86EFAC)
                              : const Color(0xFFFCA5A5),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One slice of a [SourceDonutChart].
class DonutSlice {
  final String label;
  final double value;
  final Color color;

  const DonutSlice(this.label, this.value, this.color);
}

/// A donut with the total in the middle and a legend beside it, like the
/// web dashboard's income and expense source charts.
class SourceDonutChart extends StatelessWidget {
  final List<DonutSlice> slices;
  final String emptyMessage;

  /// Text in the middle; the total of the slices unless given.
  final String centerLabel;
  final String? centerValue;

  const SourceDonutChart({
    super.key,
    required this.slices,
    required this.emptyMessage,
    this.centerLabel = 'Total',
    this.centerValue,
  });

  @override
  Widget build(BuildContext context) {
    final shown = slices.where((s) => s.value > 0).toList();
    final total = shown.fold<double>(0, (sum, s) => sum + s.value);
    if (total <= 0) return _NoChartData(emptyMessage);

    return Row(
      children: [
        SizedBox(
          width: 130,
          height: 130,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                duration: _chartAnimation,
                curve: Curves.easeOutCubic,
                PieChartData(
                  startDegreeOffset: -90,
                  sectionsSpace: 2,
                  centerSpaceRadius: 42,
                  sections: [
                    for (final s in shown)
                      PieChartSectionData(
                        value: s.value,
                        color: s.color,
                        radius: 20,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(centerLabel, style: AppTextStyles.caption),
                  Text(
                    centerValue ?? Formatters.currencyCompact(total),
                    style: AppTextStyles.subtitle1
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final s in shown)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: s.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.label,
                              style: AppTextStyles.body2.copyWith(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${Formatters.currencyCompact(s.value)}'
                              '  ·  ${(s.value / total * 100).round()}%',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Income per account as horizontal bars that grow in, sorted largest
/// first. Easier to read on a phone than the web's vertical bar chart.
class IncomeByAccountBars extends StatelessWidget {
  final List<AccountIncome> accounts;

  const IncomeByAccountBars({super.key, required this.accounts});

  @override
  Widget build(BuildContext context) {
    final sorted = accounts.where((a) => a.total > 0).toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    if (sorted.isEmpty) {
      return const _NoChartData('No income for this period');
    }
    final max = sorted.first.total;

    return Column(
      children: [
        for (final account in sorted.take(6))
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        account.name,
                        style: AppTextStyles.body2.copyWith(fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      Formatters.currency(account.total),
                      style: AppTextStyles.subtitle2
                          .copyWith(color: AppColors.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: account.total / max),
                  duration: _chartAnimation,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      backgroundColor: AppColors.primary50,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Rounds up to a tidy axis maximum (1, 2, 2.5 or 5 x a power of ten).
double _niceCeiling(double value) {
  if (value <= 0) return 100;
  final magnitude =
      math.pow(10, (math.log(value) / math.ln10).floor()).toDouble();
  for (final step in const [1.0, 2.0, 2.5, 5.0, 10.0]) {
    if (step * magnitude >= value) return step * magnitude;
  }
  return 10 * magnitude;
}

/// Short axis labels: 500, 1.5K, 2L (Indian lakh), 1Cr.
String _compactAmount(double value) {
  if (value >= 10000000) return '${_trim(value / 10000000)}Cr';
  if (value >= 100000) return '${_trim(value / 100000)}L';
  if (value >= 1000) return '${_trim(value / 1000)}K';
  return value.round().toString();
}

String _trim(double v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
