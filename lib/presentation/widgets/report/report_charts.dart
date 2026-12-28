import 'package:flutter/material.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/report_model.dart';
import '../../pages/dashboard/widgets/dashboard_charts.dart';

/// The three charts of the web Reports page. Every bar and slice has its
/// name and amount written beside it, so nothing depends on telling green
/// from red.
class ReportCharts extends StatelessWidget {
  final FinancialReport report;

  const ReportCharts({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final cards = [
      if (report.totalIncome > 0 || report.totalExpenses > 0)
        ChartCard(
          title: 'Income vs Expenses',
          child: SourceDonutChart(
            centerLabel: 'Net',
            centerValue: signedCompact(report.netBalance),
            emptyMessage: 'No income or expenses',
            slices: [
              DonutSlice('Income', report.totalIncome, AppColors.success),
              DonutSlice('Expenses', report.totalExpenses, AppColors.error),
            ],
          ),
        ),
      if (report.incomeByKind.isNotEmpty || report.expensesByKind.isNotEmpty)
        ChartCard(
          title: 'Category Breakdown',
          child: _CategoryBars(report: report),
        ),
      if (report.paidPending.isNotEmpty)
        ChartCard(
          title: 'Paid vs Pending',
          child: _PaidPendingBars(items: report.paidPending),
        ),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final card in cards)
                Padding(padding: const EdgeInsets.only(bottom: 12), child: card),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, card) in cards.indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: card),
            ],
          ],
        );
      },
    );
  }
}

/// Compact amount that also shortens negative numbers.
String signedCompact(double value) => value < 0
    ? '-${Formatters.currencyCompact(-value)}'
    : Formatters.currencyCompact(value);

class _BarLabel extends StatelessWidget {
  final String label;
  final String value;

  const _BarLabel(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.body2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style:
                AppTextStyles.subtitle2.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _CategoryBars extends StatelessWidget {
  final FinancialReport report;

  const _CategoryBars({required this.report});

  @override
  Widget build(BuildContext context) {
    final max = [
      ...report.incomeByKind.values,
      ...report.expensesByKind.values,
    ].reduce((a, b) => a > b ? a : b);

    List<Widget> group(String title, Map<String, double> values, Color color) {
      if (values.isEmpty) return const [];
      return [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(title, style: AppTextStyles.caption),
        ),
        for (final entry in values.entries) ...[
          _BarLabel(entry.key, Formatters.currency(entry.value)),
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (entry.value / max).clamp(0.01, 1.0),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(4),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...group('Income', report.incomeByKind, AppColors.success),
        ...group('Expenses', report.expensesByKind, AppColors.error),
      ],
    );
  }
}

class _PaidPendingBars extends StatelessWidget {
  final List<PaidPending> items;

  const _PaidPendingBars({required this.items});

  @override
  Widget build(BuildContext context) {
    final max = items.map((i) => i.total).reduce((a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in items) ...[
          _BarLabel(item.label, Formatters.currency(item.total)),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth * item.total / max;
              final both = item.paid > 0 && item.pending > 0;
              final usable = (width - (both ? 2 : 0)).clamp(4.0, width + 4);
              return Row(
                children: [
                  if (item.paid > 0)
                    Container(
                      width: usable * item.paid / item.total,
                      height: 10,
                      color: AppColors.success,
                    ),
                  if (both) const SizedBox(width: 2),
                  if (item.pending > 0)
                    Container(
                      width: usable * item.pending / item.total,
                      height: 10,
                      color: AppColors.error,
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            'Paid ${Formatters.currency(item.paid)}  •  '
            'Pending ${Formatters.currency(item.pending)}',
            style: AppTextStyles.caption
                .copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}
