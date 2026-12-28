import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/printing/printing.dart';
import '../../../core/responsive/fluid.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/report_model.dart';
import '../../../injection_container.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/report/report_cubit.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/printer_alert.dart';
import '../../widgets/report/report_charts.dart';
import '../../widgets/report/report_pdf.dart';

/// Financial Report, matching the web Reports page: income, expenses and
/// pending amounts of a period, with charts, PDF and thermal printing.
class FinancialReportPage extends StatefulWidget {
  const FinancialReportPage({super.key});

  @override
  State<FinancialReportPage> createState() => _FinancialReportPageState();
}

class _FinancialReportPageState extends State<FinancialReportPage> {
  bool _printing = false;

  ReportCubit get _cubit => context.read<ReportCubit>();

  String get _templeName =>
      context.read<AuthBloc>().currentUser?.temple?.name ?? 'Temple';

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  Future<void> _selectPeriod(ReportPeriod period) async {
    if (period != ReportPeriod.custom) {
      _cubit.selectPeriod(period);
      return;
    }
    final range = _cubit.state.range;
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: range.start, end: range.end),
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null && mounted) {
      _cubit.selectRange(ReportRange(picked.start, picked.end));
    }
  }

  void _showPdf(FinancialReport report, ReportRange range) => showReportPdf(
        context,
        report: report,
        range: range,
        templeName: _templeName,
      );

  Future<void> _print(FinancialReport report, ReportRange range) async {
    final printer = sl<PrinterService>();
    final templeName = _templeName;
    void savePdf(BuildContext context) => showReportPdf(
          context,
          report: report,
          range: range,
          templeName: templeName,
        );
    if (!printer.isConnected) {
      PrinterAlert.notConnected(receipt: 'The report', onSavePdf: savePdf);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _printing = true);
    final printed = await printer.printBytes(
      FinancialReportReceipt(
        report: report,
        range: range,
        templeName: templeName,
      ).generate(),
    );
    if (mounted) setState(() => _printing = false);
    if (printed) {
      PrinterAlert.clear();
      messenger.showSnackBar(const SnackBar(content: Text('Report printed')));
    } else {
      PrinterAlert.printFailed(receipt: 'The report', onSavePdf: savePdf);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ReportCubit>().state;
    final report = state.report;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Report'),
        actions: [
          IconButton(
            tooltip: 'PDF',
            onPressed:
                report == null ? null : () => _showPdf(report, state.range),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          IconButton(
            tooltip: 'Print receipt',
            onPressed: report == null || _printing
                ? null
                : () => _print(report, state.range),
            icon: const Icon(Icons.print_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _cubit.load,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _PeriodPicker(state: state, onSelected: _selectPeriod),
            if (state.error != null)
              ErrorState(message: state.error!, onRetry: _cubit.load)
            else if (report == null)
              const Padding(
                padding: EdgeInsets.all(64),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              FluidWidth(child: _ReportBody(report: report)),
          ],
        ),
      ),
    );
  }
}

class _PeriodPicker extends StatelessWidget {
  final ReportState state;
  final ValueChanged<ReportPeriod> onSelected;

  const _PeriodPicker({required this.state, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              for (final period in ReportPeriod.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(period.label),
                    selected: state.period == period,
                    labelStyle: AppTextStyles.body2.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    onSelected: (_) => onSelected(period),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(state.range.display, style: AppTextStyles.subtitle2),
        ),
      ],
    );
  }
}

class _ReportBody extends StatelessWidget {
  final FinancialReport report;

  const _ReportBody({required this.report});

  @override
  Widget build(BuildContext context) {
    final net = report.netBalance;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  label: 'Total Income',
                  amount: report.totalIncome,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  label: 'Total Expenses',
                  amount: report.totalExpenses,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SummaryCard(
            label: 'Net Balance',
            amount: net,
            color: net >= 0 ? AppColors.success : AppColors.error,
          ),
          const SizedBox(height: 12),
          if (report.receivables > 0 || report.payables > 0) ...[
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    label: 'Pending Receivables',
                    amount: report.receivables,
                    color: AppColors.error,
                    caption: '${report.receivablesCount} bookings',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    label: 'Pending Payables',
                    amount: report.payables,
                    color: AppColors.error,
                    caption: '${report.payablesCount} items',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (report.isEmpty)
            const EmptyState(
              icon: Icons.bar_chart,
              title: 'No income or expenses in this period',
            )
          else ...[
            ReportCharts(report: report),
            _Group(
              title: 'Income',
              amount: report.totalIncome,
              color: AppColors.success,
              sections: report.income,
            ),
            _Group(
              title: 'Expenses',
              amount: report.totalExpenses,
              color: AppColors.error,
              sections: report.expenses,
            ),
            _Group(
              title: 'Pending Receivables',
              amount: report.receivables,
              color: AppColors.error,
              sections: report.pendingReceivables,
            ),
            _Group(
              title: 'Pending Payables',
              amount: report.payables,
              color: AppColors.error,
              sections: report.pendingPayables,
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final String? caption;

  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: AppTextStyles.body2),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                Formatters.currency(amount),
                style: AppTextStyles.headline3.copyWith(color: color),
              ),
            ),
            if (caption != null) Text(caption!, style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final double amount;
  final Color color;
  final List<ReportSection> sections;

  const _Group({
    required this.title,
    required this.amount,
    required this.color,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    if (sections.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(title, style: AppTextStyles.headline3),
              Text(
                Formatters.currency(amount),
                style: AppTextStyles.headline3.copyWith(color: color),
              ),
            ],
          ),
        ),
        for (final section in sections) _SectionCard(section: section),
      ],
    );
  }
}

/// One table as a card. Each row shows its name and amount, with the
/// other columns below, so nothing scrolls sideways on a phone.
class _SectionCard extends StatefulWidget {
  final ReportSection section;

  const _SectionCard({required this.section});

  @override
  State<_SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<_SectionCard> {
  static const _shortLength = 10;

  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final lines =
        _showAll ? section.lines : section.lines.take(_shortLength).toList();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(section.title, style: AppTextStyles.subtitle1),
                      Text(section.count, style: AppTextStyles.caption),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Formatters.currency(section.headline),
                  style: AppTextStyles.subtitle1.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            for (final line in lines)
              _LineRow(
                name: line.name,
                details: line.details,
                amount: line.amount,
                paid: line.paid,
                pending: line.pending,
              ),
            if (lines.length < section.lines.length)
              TextButton(
                onPressed: () => setState(() => _showAll = true),
                child: Text('Show all ${section.lines.length}'),
              ),
            const Divider(height: 12),
            _LineRow(
              name: 'Total',
              amount: section.total,
              paid: section.paid,
              pending: section.pending,
              bold: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  final String name;
  final String details;
  final double amount;
  final double? paid;
  final double? pending;
  final bool bold;

  const _LineRow({
    required this.name,
    this.details = '',
    required this.amount,
    this.paid,
    this.pending,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final main = AppTextStyles.body2.copyWith(
      color: AppColors.textPrimary,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
    );
    Text part(String label, double value, Color color) => Text(
          '$label ${Formatters.currency(value)}',
          style: AppTextStyles.caption.copyWith(
            color: value > 0 ? color : AppColors.textHint,
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(name, style: main)),
              const SizedBox(width: 8),
              Text(Formatters.currency(amount), style: main),
            ],
          ),
          if (details.isNotEmpty) Text(details, style: AppTextStyles.caption),
          if (paid != null && pending != null)
            Wrap(
              spacing: 12,
              children: [
                part('Paid', paid!, AppColors.success),
                part('Pending', pending!, AppColors.error),
              ],
            ),
        ],
      ),
    );
  }
}
