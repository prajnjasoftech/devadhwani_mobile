import 'package:equatable/equatable.dart';

/// Reads an amount the server may send as a number or a string.
double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

Map<String, double> _toAmountMap(dynamic value) {
  if (value is! Map) return const {};
  return value.map((k, v) => MapEntry(k.toString(), _toDouble(v)));
}

class DashboardStatsModel extends Equatable {
  final TodayStats today;
  final MonthlyStats monthly;
  final OutstandingStats outstanding;
  final FinancialSummary? financial;
  final DashboardCharts? charts;
  final List<TodayScheduleItem> todaySchedule;
  final List<RecentBooking> recentBookings;

  const DashboardStatsModel({
    required this.today,
    required this.monthly,
    required this.outstanding,
    this.financial,
    this.charts,
    this.todaySchedule = const [],
    this.recentBookings = const [],
  });

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      today: TodayStats.fromJson(json['today'] as Map<String, dynamic>),
      monthly: MonthlyStats.fromJson(json['monthly'] as Map<String, dynamic>),
      outstanding:
          OutstandingStats.fromJson(json['outstanding'] as Map<String, dynamic>),
    );
  }

  DashboardStatsModel copyWith({
    TodayStats? today,
    MonthlyStats? monthly,
    OutstandingStats? outstanding,
    FinancialSummary? financial,
    DashboardCharts? charts,
    List<TodayScheduleItem>? todaySchedule,
    List<RecentBooking>? recentBookings,
  }) {
    return DashboardStatsModel(
      today: today ?? this.today,
      monthly: monthly ?? this.monthly,
      outstanding: outstanding ?? this.outstanding,
      financial: financial ?? this.financial,
      charts: charts ?? this.charts,
      todaySchedule: todaySchedule ?? this.todaySchedule,
      recentBookings: recentBookings ?? this.recentBookings,
    );
  }

  @override
  List<Object?> get props =>
      [today, monthly, outstanding, financial, charts, todaySchedule, recentBookings];
}

class TodayStats extends Equatable {
  final int bookingsCount;
  final double bookingsAmount;
  final int poojasScheduled;
  final int poojasCompleted;
  final double collectionsAmount;

  const TodayStats({
    required this.bookingsCount,
    required this.bookingsAmount,
    required this.poojasScheduled,
    required this.poojasCompleted,
    required this.collectionsAmount,
  });

  factory TodayStats.fromJson(Map<String, dynamic> json) {
    return TodayStats(
      bookingsCount: json['bookings_count'] as int? ?? 0,
      bookingsAmount: (json['bookings_amount'] as num?)?.toDouble() ?? 0.0,
      poojasScheduled: json['poojas_scheduled'] as int? ?? 0,
      poojasCompleted: json['poojas_completed'] as int? ?? 0,
      collectionsAmount: (json['collections_amount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  int get poojasPending => poojasScheduled - poojasCompleted;

  double get poojasProgress =>
      poojasScheduled > 0 ? poojasCompleted / poojasScheduled : 0.0;

  @override
  List<Object?> get props => [
        bookingsCount,
        bookingsAmount,
        poojasScheduled,
        poojasCompleted,
        collectionsAmount,
      ];
}

class MonthlyStats extends Equatable {
  final int bookingsCount;
  final double bookingsAmount;
  final double collectionsAmount;
  final int poojasCompleted;

  const MonthlyStats({
    required this.bookingsCount,
    required this.bookingsAmount,
    required this.collectionsAmount,
    required this.poojasCompleted,
  });

  factory MonthlyStats.fromJson(Map<String, dynamic> json) {
    return MonthlyStats(
      bookingsCount: json['bookings_count'] as int? ?? 0,
      bookingsAmount: (json['bookings_amount'] as num?)?.toDouble() ?? 0.0,
      collectionsAmount: (json['collections_amount'] as num?)?.toDouble() ?? 0.0,
      poojasCompleted: json['poojas_completed'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        bookingsCount,
        bookingsAmount,
        collectionsAmount,
        poojasCompleted,
      ];
}

class OutstandingStats extends Equatable {
  final int bookingsCount;
  final double totalAmount;

  const OutstandingStats({
    required this.bookingsCount,
    required this.totalAmount,
  });

  factory OutstandingStats.fromJson(Map<String, dynamic> json) {
    final totalValue = json['total_amount'];
    final total = totalValue is String
        ? double.tryParse(totalValue) ?? 0.0
        : (totalValue as num?)?.toDouble() ?? 0.0;

    return OutstandingStats(
      bookingsCount: json['bookings_count'] as int? ?? 0,
      totalAmount: total,
    );
  }

  @override
  List<Object?> get props => [bookingsCount, totalAmount];
}

class FinancialSummary extends Equatable {
  final double totalIncome;
  final double totalExpense;
  final double netBalance;
  final double pendingReceivables;
  final int bookingsCount;
  final int donationsCount;
  final int todayPoojasCount;

  /// Income split by source: booking, donation.
  final Map<String, double> incomeBySource;

  /// Expense split by source: purchase, expense, salary, employee_payment.
  final Map<String, double> expenseBySource;

  const FinancialSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
    required this.pendingReceivables,
    this.bookingsCount = 0,
    this.donationsCount = 0,
    this.todayPoojasCount = 0,
    this.incomeBySource = const {},
    this.expenseBySource = const {},
  });

  factory FinancialSummary.fromJson(Map<String, dynamic> json) {
    final financial = json['financial'] as Map<String, dynamic>? ?? {};
    final counts = json['counts'] as Map<String, dynamic>? ?? {};

    return FinancialSummary(
      totalIncome: (financial['total_income'] as num?)?.toDouble() ?? 0.0,
      totalExpense: (financial['total_expense'] as num?)?.toDouble() ?? 0.0,
      netBalance: (financial['net_balance'] as num?)?.toDouble() ?? 0.0,
      pendingReceivables: (financial['pending_receivables'] as num?)?.toDouble() ?? 0.0,
      bookingsCount: counts['bookings'] as int? ?? 0,
      donationsCount: counts['donations'] as int? ?? 0,
      todayPoojasCount: counts['today_poojas'] as int? ?? 0,
      incomeBySource: _toAmountMap(json['income_by_source']),
      expenseBySource: _toAmountMap(json['expense_by_source']),
    );
  }

  @override
  List<Object?> get props => [
        totalIncome,
        totalExpense,
        netBalance,
        pendingReceivables,
        bookingsCount,
        donationsCount,
        todayPoojasCount,
        incomeBySource,
        expenseBySource,
      ];
}

/// Chart data from /dashboard/charts, the same data the web dashboard uses.
class DashboardCharts extends Equatable {
  final List<DateTime> dates;
  final List<double> dailyIncome;
  final List<double> dailyExpense;
  final List<AccountIncome> incomeByAccount;

  const DashboardCharts({
    this.dates = const [],
    this.dailyIncome = const [],
    this.dailyExpense = const [],
    this.incomeByAccount = const [],
  });

  factory DashboardCharts.fromJson(Map<String, dynamic> json) {
    final trend = json['daily_trend'] as Map<String, dynamic>? ?? {};
    final dates = (trend['dates'] as List<dynamic>? ?? [])
        .map((d) => DateTime.tryParse(d.toString()))
        .whereType<DateTime>()
        .toList();
    List<double> amounts(String key) =>
        (trend[key] as List<dynamic>? ?? []).map(_toDouble).toList();

    return DashboardCharts(
      dates: dates,
      dailyIncome: amounts('income'),
      dailyExpense: amounts('expense'),
      incomeByAccount: (json['income_by_account'] as List<dynamic>? ?? [])
          .map((e) => AccountIncome.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// The trend up to today: days still to come in the period are left off,
  /// so the line doesn't drop to zero after today.
  DashboardCharts get upToToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final keep = dates.where((d) => !d.isAfter(today)).length;
    if (keep == dates.length) return this;
    return DashboardCharts(
      dates: dates.take(keep).toList(),
      dailyIncome: dailyIncome.take(keep).toList(),
      dailyExpense: dailyExpense.take(keep).toList(),
      incomeByAccount: incomeByAccount,
    );
  }

  bool get hasTrend =>
      dates.length > 1 &&
      (dailyIncome.any((v) => v > 0) || dailyExpense.any((v) => v > 0));

  @override
  List<Object?> get props => [dates, dailyIncome, dailyExpense, incomeByAccount];
}

class AccountIncome extends Equatable {
  final String name;
  final double total;

  const AccountIncome({required this.name, required this.total});

  factory AccountIncome.fromJson(Map<String, dynamic> json) {
    return AccountIncome(
      name: json['name'] as String? ?? 'Account',
      total: _toDouble(json['total']),
    );
  }

  @override
  List<Object?> get props => [name, total];
}

class TodayScheduleItem extends Equatable {
  final String poojaName;
  final String deityName;
  final int totalCount;
  final int pendingCount;
  final int completedCount;

  const TodayScheduleItem({
    required this.poojaName,
    required this.deityName,
    required this.totalCount,
    required this.pendingCount,
    required this.completedCount,
  });

  factory TodayScheduleItem.fromJson(Map<String, dynamic> json) {
    return TodayScheduleItem(
      poojaName: json['pooja_name'] as String? ?? 'Unknown',
      deityName: json['deity_name'] as String? ?? 'General',
      totalCount: json['total_count'] as int? ?? 0,
      pendingCount: json['pending_count'] as int? ?? 0,
      completedCount: json['completed_count'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [poojaName, deityName, totalCount, pendingCount, completedCount];
}

class RecentBooking extends Equatable {
  final int id;
  final String bookingNumber;
  final String? contactName;
  final double totalAmount;
  final double balanceAmount;
  final String paymentStatus;
  final String bookingDate;
  final List<String> poojas;

  const RecentBooking({
    required this.id,
    required this.bookingNumber,
    this.contactName,
    required this.totalAmount,
    required this.balanceAmount,
    required this.paymentStatus,
    required this.bookingDate,
    this.poojas = const [],
  });

  factory RecentBooking.fromJson(Map<String, dynamic> json) {
    // Handle amounts as string or number
    final totalValue = json['total_amount'];
    final total = totalValue is String
        ? double.tryParse(totalValue) ?? 0.0
        : (totalValue as num?)?.toDouble() ?? 0.0;

    final balanceValue = json['balance_amount'];
    final balance = balanceValue is String
        ? double.tryParse(balanceValue) ?? 0.0
        : (balanceValue as num?)?.toDouble() ?? 0.0;

    return RecentBooking(
      id: json['id'] as int,
      bookingNumber: json['booking_number'] as String,
      contactName: json['contact_name'] as String?,
      totalAmount: total,
      balanceAmount: balance,
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      bookingDate: json['booking_date'] as String? ?? '',
      poojas: (json['poojas'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    );
  }

  @override
  List<Object?> get props => [id, bookingNumber, contactName, totalAmount, balanceAmount, paymentStatus, bookingDate, poojas];
}
