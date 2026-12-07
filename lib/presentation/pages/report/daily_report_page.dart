import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/printing/esc_pos_generator.dart' as esc;
import '../../../core/printing/printer_service.dart';
import '../../../core/responsive/responsive.dart';
import '../../../data/models/report_model.dart';
import '../../../injection_container.dart';
import '../../bloc/report/report_bloc.dart';

class DailyReportPage extends StatefulWidget {
  const DailyReportPage({super.key});

  @override
  State<DailyReportPage> createState() => _DailyReportPageState();
}

class _DailyReportPageState extends State<DailyReportPage> {
  final _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '\u20B9');
  final _dateFormat = DateFormat('EEEE, dd MMMM yyyy');
  final _printerService = sl<PrinterService>();

  @override
  void initState() {
    super.initState();
    context.read<ReportBloc>().add(const LoadDailyReport());
  }

  @override
  Widget build(BuildContext context) {
    final screenType = context.screenType;
    final isTablet = screenType != ScreenType.compact;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Report'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => _printReport(context),
            tooltip: 'Print Report',
          ),
        ],
      ),
      body: BlocConsumer<ReportBloc, ReportState>(
        listener: (context, state) {
          if (state is ReportLoaded && state.message != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message!)));
          }
        },
        builder: (context, state) {
          if (state is ReportLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is ReportError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<ReportBloc>().add(const LoadDailyReport()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is ReportLoaded) {
            return RefreshIndicator(
              onRefresh: () async {
                context.read<ReportBloc>().add(ChangeDailyReportDate(state.selectedDate));
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(isTablet ? 24 : 16),
                child: isTablet ? _buildTabletLayout(state) : _buildMobileLayout(state),
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildMobileLayout(ReportLoaded state) {
    final report = state.dailyReport;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDateSelector(state),
        const SizedBox(height: 16),
        _buildSummaryCards(report),
        const SizedBox(height: 16),
        _buildNetIncomeCard(report),
        const SizedBox(height: 24),
        if (report.collectionsByMethod.isNotEmpty) ...[
          _buildSectionTitle('Collections by Payment Method'),
          const SizedBox(height: 8),
          _buildBreakdownList(
            report.collectionsByMethod.map((e) => CategoryBreakdown(name: e.method.replaceAll('_', ' ').toUpperCase(), amount: e.amount, count: e.count)).toList(),
          ),
          const SizedBox(height: 24),
        ],
        if (report.donationsByHead.isNotEmpty) ...[
          _buildSectionTitle('Donations by Head'),
          const SizedBox(height: 8),
          _buildBreakdownList(report.donationsByHead),
          const SizedBox(height: 24),
        ],
        if (report.expensesByCategory.isNotEmpty) ...[
          _buildSectionTitle('Expenses by Category'),
          const SizedBox(height: 8),
          _buildBreakdownList(report.expensesByCategory, isExpense: true),
        ],
      ],
    );
  }

  Widget _buildTabletLayout(ReportLoaded state) {
    final report = state.dailyReport;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDateSelector(state),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  _buildSummaryCards(report, crossAxisCount: 2),
                  const SizedBox(height: 16),
                  _buildNetIncomeCard(report),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (report.collectionsByMethod.isNotEmpty) ...[
                    _buildSectionTitle('Collections by Payment Method'),
                    const SizedBox(height: 8),
                    _buildBreakdownCard(
                      report.collectionsByMethod.map((e) => CategoryBreakdown(name: e.method.replaceAll('_', ' ').toUpperCase(), amount: e.amount, count: e.count)).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (report.donationsByHead.isNotEmpty)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Donations by Head'),
                              const SizedBox(height: 8),
                              _buildBreakdownCard(report.donationsByHead),
                            ],
                          ),
                        ),
                      if (report.donationsByHead.isNotEmpty && report.expensesByCategory.isNotEmpty) const SizedBox(width: 16),
                      if (report.expensesByCategory.isNotEmpty)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Expenses by Category'),
                              const SizedBox(height: 8),
                              _buildBreakdownCard(report.expensesByCategory, isExpense: true),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDateSelector(ReportLoaded state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () {
                final newDate = state.selectedDate.subtract(const Duration(days: 1));
                context.read<ReportBloc>().add(ChangeDailyReportDate(newDate));
              },
            ),
            Expanded(
              child: InkWell(
                onTap: () async {
                  final date = await showDatePicker(context: context, initialDate: state.selectedDate, firstDate: DateTime(2020), lastDate: DateTime.now());
                  if (date != null) context.read<ReportBloc>().add(ChangeDailyReportDate(date));
                },
                child: Column(
                  children: [
                    Text(
                      _dateFormat.format(state.selectedDate),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    if (state.isRefreshing) const Padding(padding: EdgeInsets.only(top: 4), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: state.selectedDate.isBefore(DateTime.now().subtract(const Duration(days: 1)))
                  ? () {
                      final newDate = state.selectedDate.add(const Duration(days: 1));
                      context.read<ReportBloc>().add(ChangeDailyReportDate(newDate));
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(DailyReportModel report, {int crossAxisCount = 2}) {
    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _buildSummaryCard('Bookings', report.bookings.count, report.bookings.amount, Icons.event_note, Colors.blue),
        _buildSummaryCard('Donations', report.donations.count, report.donations.amount, Icons.volunteer_activism, Colors.green),
        _buildSummaryCard('Purchases', report.purchases.count, report.purchases.amount, Icons.shopping_cart, Colors.orange),
        _buildSummaryCard('Expenses', report.expenses.count, report.expenses.amount, Icons.receipt_long, Colors.red),
      ],
    );
  }

  Widget _buildSummaryCard(String title, int count, double amount, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [Icon(icon, color: color, size: 20), const SizedBox(width: 8), Text(title, style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500))]),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_currencyFormat.format(amount), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: color)),
                Text('$count transactions', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetIncomeCard(DailyReportModel report) {
    final isPositive = report.netIncome >= 0;

    return Card(
      color: isPositive ? Colors.green[50] : Colors.red[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Net Income', style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(_currencyFormat.format(report.netIncome), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: isPositive ? Colors.green[700] : Colors.red[700])),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(children: [Icon(Icons.arrow_upward, size: 16, color: Colors.green[700]), Text(' ${_currencyFormat.format(report.totalIncome)}', style: TextStyle(color: Colors.green[700]))]),
                const SizedBox(height: 4),
                Row(children: [Icon(Icons.arrow_downward, size: 16, color: Colors.red[700]), Text(' ${_currencyFormat.format(report.totalOutflow)}', style: TextStyle(color: Colors.red[700]))]),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold));
  }

  Widget _buildBreakdownList(List<CategoryBreakdown> items, {bool isExpense = false}) {
    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = items[index];
          return ListTile(
            title: Text(item.name),
            subtitle: Text('${item.count} transactions'),
            trailing: Text(_currencyFormat.format(item.amount), style: TextStyle(fontWeight: FontWeight.bold, color: isExpense ? Colors.red[700] : Colors.green[700])),
          );
        },
      ),
    );
  }

  Widget _buildBreakdownCard(List<CategoryBreakdown> items, {bool isExpense = false}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: items
              .map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                              Text('${item.count} transactions', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                            ],
                          ),
                        ),
                        Text(_currencyFormat.format(item.amount), style: TextStyle(fontWeight: FontWeight.bold, color: isExpense ? Colors.red[700] : Colors.green[700])),
                      ],
                    ),
                  ))
              .toList(),
        ),
      ),
    );
  }

  Future<void> _printReport(BuildContext context) async {
    final state = context.read<ReportBloc>().state;
    if (state is! ReportLoaded) return;

    if (!_printerService.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No printer connected. Go to Settings > Printer')));
      return;
    }

    try {
      final report = state.dailyReport;
      final bytes = _generateDailyReportReceipt(report);
      await _printerService.printBytes(bytes);

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report sent to printer')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Print failed: $e')));
    }
  }

  List<int> _generateDailyReportReceipt(DailyReportModel report) {
    final generator = esc.EscPosGenerator();
    final dateStr = DateFormat('dd/MM/yyyy').format(report.date);

    generator
        .initialize()
        .header('DAILY REPORT')
        .footer(dateStr)
        .emptyLine()
        .hr()
        .bold(true)
        .textLn('SUMMARY')
        .bold(false)
        .emptyLine()
        .row('Bookings (${report.bookings.count})', _currencyFormat.format(report.bookings.amount))
        .row('Donations (${report.donations.count})', _currencyFormat.format(report.donations.amount))
        .textLn('--------------------------------')
        .amount('Total Income', _currencyFormat.format(report.totalIncome))
        .emptyLine()
        .row('Purchases (${report.purchases.count})', _currencyFormat.format(report.purchases.amount))
        .row('Expenses (${report.expenses.count})', _currencyFormat.format(report.expenses.amount))
        .textLn('--------------------------------')
        .amount('Total Outflow', _currencyFormat.format(report.totalOutflow))
        .hr()
        .amount('NET INCOME', _currencyFormat.format(report.netIncome))
        .hr();

    if (report.collectionsByMethod.isNotEmpty) {
      generator.emptyLine().bold(true).textLn('COLLECTIONS BY METHOD').bold(false).emptyLine();
      for (final item in report.collectionsByMethod) {
        generator.row(item.method.toUpperCase(), _currencyFormat.format(item.amount));
      }
    }

    generator.emptyLine(2).footer('Printed: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}').emptyLine().cut();

    return generator.build();
  }
}
