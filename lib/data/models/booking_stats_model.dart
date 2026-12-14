import 'package:equatable/equatable.dart';

double _toDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? 0;
}

/// Response of `GET /bookings/stats` (shown above the bookings list).
class BookingStatsModel extends Equatable {
  final int todayBookings;
  final double todayAmount;
  final double todayCollected;
  final int monthBookings;
  final double monthAmount;
  final double monthCollected;
  final int outstandingCount;
  final double outstandingAmount;

  const BookingStatsModel({
    this.todayBookings = 0,
    this.todayAmount = 0,
    this.todayCollected = 0,
    this.monthBookings = 0,
    this.monthAmount = 0,
    this.monthCollected = 0,
    this.outstandingCount = 0,
    this.outstandingAmount = 0,
  });

  factory BookingStatsModel.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] ?? json) as Map<String, dynamic>;
    final today = (data['today'] ?? const {}) as Map<String, dynamic>;
    final month = (data['month'] ?? const {}) as Map<String, dynamic>;
    final outstanding =
        (data['outstanding'] ?? const {}) as Map<String, dynamic>;
    return BookingStatsModel(
      todayBookings: _toInt(today['bookings']),
      todayAmount: _toDouble(today['amount']),
      todayCollected: _toDouble(today['collected']),
      monthBookings: _toInt(month['bookings']),
      monthAmount: _toDouble(month['amount']),
      monthCollected: _toDouble(month['collected']),
      outstandingCount: _toInt(outstanding['count']),
      outstandingAmount: _toDouble(outstanding['amount']),
    );
  }

  @override
  List<Object?> get props => [
        todayBookings,
        todayAmount,
        todayCollected,
        monthBookings,
        monthAmount,
        monthCollected,
        outstandingCount,
        outstandingAmount,
      ];
}
