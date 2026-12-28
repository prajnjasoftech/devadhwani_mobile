import 'package:intl/intl.dart';

import '../../../data/models/report_model.dart';
import '../esc_pos_generator.dart';

/// The financial report for the thermal printer: the summary, then every
/// section with its rows. Pending entries print as totals only, because a
/// long period can have hundreds of them; the PDF lists them all.
class FinancialReportReceipt {
  final FinancialReport report;
  final ReportRange range;
  final String templeName;

  const FinancialReportReceipt({
    required this.report,
    required this.range,
    required this.templeName,
  });

  static final _money = NumberFormat.currency(locale: 'en_IN', symbol: 'Rs.');

  List<int> generate() {
    final g = EscPosGenerator()
        .initialize()
        .header(templeName)
        .subheader('FINANCIAL REPORT')
        .footer(range.display)
        .hr()
        .row('Total Income', _money.format(report.totalIncome))
        .row('Total Expenses', _money.format(report.totalExpenses))
        .amount('NET BALANCE', _money.format(report.netBalance))
        .hr();

    void sections(String title, List<ReportSection> list) {
      if (list.isEmpty) return;
      g.emptyLine().subheader(title);
      for (final section in list) {
        g.emptyLine().bold(true).textLn(section.title).bold(false);
        for (final line in section.lines) {
          g.row(line.name, _money.format(line.amount));
        }
        g.hr().amount('Total', _money.format(section.total));
        if (section.hasPaid) {
          g
              .row('Paid', _money.format(section.paid))
              .row('Pending', _money.format(section.pending));
        }
      }
    }

    sections('INCOME', report.income);
    sections('EXPENSES', report.expenses);

    final pending = [...report.pendingReceivables, ...report.pendingPayables];
    if (pending.isNotEmpty) {
      g.emptyLine().subheader('PENDING AMOUNTS');
      for (final section in pending) {
        g.row(section.title, _money.format(section.headline));
      }
    }

    final printed = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    return g.emptyLine().footer('Printed: $printed').emptyLine(3).cut().build();
  }
}
