import 'package:equatable/equatable.dart';

class DashboardStatsModel extends Equatable {
  final TodayStats today;
  final MonthlyStats monthly;
  final OutstandingStats outstanding;
  final FinancialSummary? financial;
  final List<TodayScheduleItem> todaySchedule;
  final List<RecentBooking> recentBookings;

  const DashboardStatsModel({
    required this.today,
    required this.monthly,
    required this.outstanding,
    this.financial,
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
    List<TodayScheduleItem>? todaySchedule,
    List<RecentBooking>? recentBookings,
  }) {
    return DashboardStatsModel(
      today: today ?? this.today,
      monthly: monthly ?? this.monthly,
      outstanding: outstanding ?? this.outstanding,
      financial: financial ?? this.financial,
      todaySchedule: todaySchedule ?? this.todaySchedule,
      recentBookings: recentBookings ?? this.recentBookings,
    );
  }

  @override
  List<Object?> get props => [today, monthly, outstanding, financial, todaySchedule, recentBookings];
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

  const FinancialSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
    required this.pendingReceivables,
    this.bookingsCount = 0,
    this.donationsCount = 0,
    this.todayPoojasCount = 0,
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
      ];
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
