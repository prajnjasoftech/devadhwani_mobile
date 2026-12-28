import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import 'spend_shared.dart';

/// Period choices of the web Reports page.
enum ReportPeriod {
  today('Today'),
  yesterday('Yesterday'),
  thisWeek('This Week'),
  thisMonth('This Month'),
  lastMonth('Last Month'),
  thisYear('This Year'),
  custom('Custom Range');

  final String label;

  const ReportPeriod(this.label);
}

/// First and last day of a report, both included.
class ReportRange extends Equatable {
  final DateTime start;
  final DateTime end;

  const ReportRange(this.start, this.end);

  /// The dates of [period], by the same rules as the web: weeks start on
  /// Sunday, this month runs to its last day, this year to today.
  factory ReportRange.of(ReportPeriod period, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    DateTime day(int offset) => DateTime(n.year, n.month, n.day + offset);
    return switch (period) {
      ReportPeriod.yesterday => ReportRange(day(-1), day(-1)),
      ReportPeriod.thisWeek => ReportRange(day(-(n.weekday % 7)), today),
      ReportPeriod.thisMonth =>
        ReportRange(DateTime(n.year, n.month), DateTime(n.year, n.month + 1, 0)),
      ReportPeriod.lastMonth =>
        ReportRange(DateTime(n.year, n.month - 1), DateTime(n.year, n.month, 0)),
      ReportPeriod.thisYear => ReportRange(DateTime(n.year), today),
      ReportPeriod.today || ReportPeriod.custom => ReportRange(today, today),
    };
  }

  static final _display = DateFormat('dd MMM yyyy');

  /// "28 Dec 2026" or "01 Dec 2026 - 31 Dec 2026"
  String get display => start == end
      ? _display.format(start)
      : '${_display.format(start)} - ${_display.format(end)}';

  /// File name for the PDF, as the web names it.
  String get fileName => start == end
      ? 'Report-${apiDateString(start)}'
      : 'Report-${apiDateString(start)}-to-${apiDateString(end)}';

  Map<String, dynamic> toQuery() => {
        'start_date': apiDateString(start),
        'end_date': apiDateString(end),
      };

  @override
  List<Object?> get props => [start, end];
}

/// One row of a report table.
class ReportLine extends Equatable {
  final String name;

  /// The row's other columns, e.g. "Qty 4  •  3 bookings".
  final String details;
  final double amount;

  /// Null in tables without Paid and Pending columns.
  final double? paid;
  final double? pending;

  const ReportLine({
    required this.name,
    this.details = '',
    required this.amount,
    this.paid,
    this.pending,
  });

  @override
  List<Object?> get props => [name, details, amount, paid, pending];
}

/// One table of the report, e.g. "Purchases (Category-wise)".
class ReportSection extends Equatable {
  final String title;

  /// "3 categories"
  final String count;

  /// Amount beside the title.
  final double headline;
  final List<ReportLine> lines;

  /// Totals row.
  final double total;
  final double? paid;
  final double? pending;

  const ReportSection({
    required this.title,
    required this.count,
    required this.headline,
    required this.lines,
    required this.total,
    this.paid,
    this.pending,
  });

  bool get hasPaid => paid != null;

  @override
  List<Object?> get props =>
      [title, count, headline, lines, total, paid, pending];
}

/// Paid and pending part of one kind of transaction, for the chart.
class PaidPending extends Equatable {
  final String label;
  final double paid;
  final double pending;

  const PaidPending(this.label, this.paid, this.pending);

  double get total => paid + pending;

  @override
  List<Object?> get props => [label, paid, pending];
}

/// Income and expenses of a period (`GET /reports/daily`). Sections
/// without rows are left out, as on the web.
class FinancialReport extends Equatable {
  final double totalIncome;
  final double totalExpenses;
  final double netBalance;
  final double receivables;
  final int receivablesCount;
  final double payables;
  final int payablesCount;

  final List<ReportSection> income;
  final List<ReportSection> expenses;
  final List<ReportSection> pendingReceivables;
  final List<ReportSection> pendingPayables;

  /// Money in and out by kind, without empty kinds.
  final Map<String, double> incomeByKind;
  final Map<String, double> expensesByKind;
  final List<PaidPending> paidPending;

  const FinancialReport({
    this.totalIncome = 0,
    this.totalExpenses = 0,
    this.netBalance = 0,
    this.receivables = 0,
    this.receivablesCount = 0,
    this.payables = 0,
    this.payablesCount = 0,
    this.income = const [],
    this.expenses = const [],
    this.pendingReceivables = const [],
    this.pendingPayables = const [],
    this.incomeByKind = const {},
    this.expensesByKind = const {},
    this.paidPending = const [],
  });

  bool get isEmpty =>
      income.isEmpty &&
      expenses.isEmpty &&
      pendingReceivables.isEmpty &&
      pendingPayables.isEmpty;

  factory FinancialReport.fromJson(Map<String, dynamic> json) {
    final summary = _map(json['summary']);
    final income = _map(json['income']);
    final bookings = _map(income['bookings']);
    final donations = _map(income['donations']);
    final financial = _map(donations['financial']);
    final asset = _map(donations['asset']);
    final out = _map(json['expenses']);
    final purchases = _map(out['purchases']);
    final expenses = _map(out['expenses']);
    final salaries = _map(out['salaries']);
    final payments = _map(out['employee_payments']);
    final pending = _map(json['pending']);
    final receivables = _map(pending['receivables']);
    final dueBookings = _map(receivables['bookings']);
    final payables = _map(pending['payables']);
    final duePurchases = _map(payables['purchases']);
    final dueExpenses = _map(payables['expenses']);
    final dueSalaries = _map(payables['salaries']);

    ReportLine categoryLine(Map<String, dynamic> r) => ReportLine(
          name: _text(r['category_name']),
          details: _count(r['count'], 'entry', 'entries'),
          amount: _num(r['total_amount']),
          paid: _num(r['paid_amount']),
          pending: _num(r['pending_amount']),
        );

    ReportLine dueLine(
      Map<String, dynamic> r, {
      required String name,
      required List<String> details,
      String amount = 'total_amount',
    }) =>
        ReportLine(
          name: _text(r[name]),
          details: _join([
            for (final key in details) _text(r[key]),
            _label(r['payment_status']),
          ]),
          amount: _num(r[amount]),
          paid: _num(r['paid_amount']),
          pending: _num(r['balance_amount']),
        );

    return FinancialReport(
      totalIncome: _num(summary['total_income']),
      totalExpenses: _num(summary['total_expenses']),
      netBalance: _num(summary['net_balance']),
      receivables: _num(receivables['total']),
      receivablesCount: toIntValue(dueBookings['count']),
      payables: _num(payables['total']),
      payablesCount: toIntValue(duePurchases['count']) +
          toIntValue(dueExpenses['count']) +
          toIntValue(dueSalaries['count']),
      income: _sections([
        _paidSection(
          'Bookings (Pooja-wise)',
          bookings,
          _count(bookings['count'], 'pooja', 'poojas'),
          headline: 'total_amount',
          (r) => ReportLine(
            name: _text(r['pooja_name']),
            details: _join([
              'Qty ${toIntValue(r['quantity'])}',
              _count(r['bookings_count'], 'booking', 'bookings'),
            ]),
            amount: _num(r['total_amount']),
            paid: _num(r['paid_amount']),
            pending: _num(r['pending_amount']),
          ),
        ),
        _plainSection(
          'Financial Donations (Head-wise)',
          financial,
          _count(financial['count'], 'donation', 'donations'),
          total: 'total_amount',
          (r) => ReportLine(
            name: _text(r['head_name']),
            details: _count(r['count'], 'donation', 'donations'),
            amount: _num(r['total_amount']),
          ),
        ),
        _plainSection(
          'Asset Donations (Estimated value)',
          asset,
          _count(asset['count'], 'donation', 'donations'),
          total: 'total_value',
          (r) => ReportLine(
            name: _text(r['asset_type']),
            details: _count(r['count'], 'donation', 'donations'),
            amount: _num(r['total_value']),
          ),
        ),
      ]),
      expenses: _sections([
        _paidSection(
          'Purchases (Category-wise)',
          purchases,
          _count(purchases['count'], 'category', 'categories'),
          headline: 'total_paid',
          categoryLine,
        ),
        _paidSection(
          'Other Expenses (Category-wise)',
          expenses,
          _count(expenses['count'], 'category', 'categories'),
          headline: 'total_paid',
          categoryLine,
        ),
        _plainSection(
          'Salaries Paid (Employee-wise)',
          salaries,
          _count(salaries['count'], 'employee', 'employees'),
          total: 'total_paid',
          (r) => ReportLine(
            name: _text(r['employee_name']),
            details: _join([
              _text(r['employee_code']),
              _count(r['count'], 'month', 'months'),
            ]),
            amount: _num(r['total_net_salary']),
          ),
        ),
        _plainSection(
          'Other Employee Payments',
          payments,
          _count(payments['count'], 'payment', 'payments'),
          total: 'total_paid',
          (r) => ReportLine(
            name: _text(r['employee_name']),
            details: _join([
              _label(r['payment_type']),
              _text(r['payment_date']),
              r['description']?.toString() ?? '',
            ]),
            amount: _num(r['amount']),
          ),
        ),
      ]),
      pendingReceivables: _sections([
        _dueSection(
          'Pending Receivables (Bookings)',
          dueBookings,
          (r) => dueLine(
            r,
            name: 'booking_number',
            details: const ['booking_date'],
          ),
        ),
      ]),
      pendingPayables: _sections([
        _dueSection(
          'Pending Purchase Payments',
          duePurchases,
          (r) => dueLine(
            r,
            name: 'purchase_number',
            details: const ['purchase_date', 'vendor_name'],
          ),
        ),
        _dueSection(
          'Pending Expense Payments',
          dueExpenses,
          (r) => dueLine(
            r,
            name: 'expense_number',
            details: const ['expense_date', 'category'],
          ),
        ),
        _dueSection(
          'Pending Salary Payments',
          dueSalaries,
          (r) => dueLine(
            r,
            name: 'employee_name',
            details: const ['employee_code', 'month_year'],
            amount: 'net_salary',
          ),
        ),
      ]),
      incomeByKind: _positive({
        'Bookings': _num(bookings['total_paid']),
        'Donations': _num(donations['total_amount']),
      }),
      expensesByKind: _positive({
        'Purchases': _num(purchases['total_paid']),
        'Expenses': _num(expenses['total_paid']),
        'Salaries': _num(salaries['total_paid']),
        'Employee Payments': _num(payments['total_paid']),
      }),
      paidPending: [
        for (final (label, group) in [
          ('Bookings', bookings),
          ('Purchases', purchases),
          ('Expenses', expenses),
        ])
          PaidPending(
            label,
            _num(group['total_paid']),
            _num(group['total_pending']),
          ),
      ].where((p) => p.total > 0).toList(),
    );
  }

  @override
  List<Object?> get props => [
        totalIncome,
        totalExpenses,
        netBalance,
        receivables,
        receivablesCount,
        payables,
        payablesCount,
        income,
        expenses,
        pendingReceivables,
        pendingPayables,
        incomeByKind,
        expensesByKind,
        paidPending,
      ];
}

typedef _LineParser = ReportLine Function(Map<String, dynamic> row);

double _num(dynamic value) => toDoubleValue(value);

Map<String, dynamic> _map(dynamic value) =>
    value is Map<String, dynamic> ? value : const {};

String _text(dynamic value) => toNullableString(value) ?? '-';

/// "bonus" -> "Bonus"
String _label(dynamic value) {
  final text = _text(value);
  return text[0].toUpperCase() + text.substring(1);
}

String _join(List<String> parts) =>
    parts.where((p) => p.isNotEmpty).join('  •  ');

String _count(dynamic value, String one, String many) {
  final n = toIntValue(value);
  return '$n ${n == 1 ? one : many}';
}

Map<String, double> _positive(Map<String, double> values) =>
    {for (final e in values.entries) if (e.value > 0) e.key: e.value};

List<ReportSection> _sections(List<ReportSection> all) =>
    all.where((s) => s.lines.isNotEmpty).toList();

List<ReportLine> _lines(Map<String, dynamic> group, _LineParser parse) => [
      for (final row in group['data'] as List<dynamic>? ?? const [])
        parse(_map(row)),
    ];

ReportSection _paidSection(
  String title,
  Map<String, dynamic> group,
  String count,
  _LineParser parse, {
  required String headline,
}) =>
    ReportSection(
      title: title,
      count: count,
      headline: _num(group[headline]),
      lines: _lines(group, parse),
      total: _num(group['total_amount']),
      paid: _num(group['total_paid']),
      pending: _num(group['total_pending']),
    );

ReportSection _plainSection(
  String title,
  Map<String, dynamic> group,
  String count,
  _LineParser parse, {
  required String total,
}) =>
    ReportSection(
      title: title,
      count: count,
      headline: _num(group[total]),
      lines: _lines(group, parse),
      total: _num(group[total]),
    );

ReportSection _dueSection(
  String title,
  Map<String, dynamic> group,
  _LineParser parse,
) {
  final lines = _lines(group, parse);
  return ReportSection(
    title: title,
    count: _count(group['count'], 'entry', 'entries'),
    headline: _num(group['total']),
    lines: lines,
    total: lines.fold(0, (sum, l) => sum + l.amount),
    paid: lines.fold<double>(0, (sum, l) => sum + (l.paid ?? 0)),
    pending: _num(group['total']),
  );
}
