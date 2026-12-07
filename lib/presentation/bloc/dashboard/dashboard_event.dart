part of 'dashboard_bloc.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

class LoadDashboard extends DashboardEvent {
  final DateFilter filter;

  const LoadDashboard({this.filter = DateFilter.thisMonth});

  @override
  List<Object?> get props => [filter];
}

class RefreshDashboard extends DashboardEvent {}

class ChangeDateFilter extends DashboardEvent {
  final DateFilter filter;

  const ChangeDateFilter(this.filter);

  @override
  List<Object?> get props => [filter];
}

enum DateFilter {
  today('Today'),
  yesterday('Yesterday'),
  thisWeek('This Week'),
  thisMonth('This Month'),
  lastMonth('Last Month');

  final String label;
  const DateFilter(this.label);

  Map<String, String> get dateRange {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (this) {
      case DateFilter.today:
        return {
          'start_date': _formatDate(today),
          'end_date': _formatDate(today),
        };
      case DateFilter.yesterday:
        final yesterday = today.subtract(const Duration(days: 1));
        return {
          'start_date': _formatDate(yesterday),
          'end_date': _formatDate(yesterday),
        };
      case DateFilter.thisWeek:
        final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
        return {
          'start_date': _formatDate(startOfWeek),
          'end_date': _formatDate(today),
        };
      case DateFilter.thisMonth:
        final startOfMonth = DateTime(now.year, now.month, 1);
        final endOfMonth = DateTime(now.year, now.month + 1, 0);
        return {
          'start_date': _formatDate(startOfMonth),
          'end_date': _formatDate(endOfMonth),
        };
      case DateFilter.lastMonth:
        final startOfLastMonth = DateTime(now.year, now.month - 1, 1);
        final endOfLastMonth = DateTime(now.year, now.month, 0);
        return {
          'start_date': _formatDate(startOfLastMonth),
          'end_date': _formatDate(endOfLastMonth),
        };
    }
  }

  static String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
