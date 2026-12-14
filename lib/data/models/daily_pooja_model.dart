import 'package:equatable/equatable.dart';
import '../../core/utils/nakshatra_names.dart';

class DailyPoojaScheduleModel extends Equatable {
  final int id;
  final int bookingItemId;
  final String? bookingReference;
  final int poojaId;
  final String poojaName;
  final int? deityId;
  final String? deityName;
  final String beneficiaryName;
  final String? nakshathra;
  final String? gotra;
  final DateTime scheduledDate;
  final String? scheduledTime;
  final bool isCompleted;
  final DateTime? completedAt;
  final int? completedBy;
  final String? completedByName;

  const DailyPoojaScheduleModel({
    required this.id,
    required this.bookingItemId,
    this.bookingReference,
    required this.poojaId,
    required this.poojaName,
    this.deityId,
    this.deityName,
    required this.beneficiaryName,
    this.nakshathra,
    this.gotra,
    required this.scheduledDate,
    this.scheduledTime,
    this.isCompleted = false,
    this.completedAt,
    this.completedBy,
    this.completedByName,
  });

  factory DailyPoojaScheduleModel.fromJson(Map<String, dynamic> json) {
    return DailyPoojaScheduleModel(
      id: json['id'] as int,
      bookingItemId: json['booking_item_id'] as int,
      bookingReference: json['booking_reference'] as String?,
      poojaId: json['pooja_id'] as int,
      poojaName: json['pooja_name'] as String? ??
          json['pooja']?['name'] as String? ??
          'Pooja',
      deityId: json['deity_id'] as int?,
      deityName:
          json['deity_name'] as String? ?? json['deity']?['name'] as String?,
      beneficiaryName: json['beneficiary_name'] as String? ??
          json['name'] as String? ??
          'Unknown',
      nakshathra: malayalamNakshatraName(
        json['nakshathra'] as String? ?? json['nakshatra']?['name'] as String?,
      ),
      gotra: json['gotra'] as String?,
      scheduledDate: DateTime.parse(json['scheduled_date'] as String),
      scheduledTime: json['scheduled_time'] as String?,
      isCompleted: json['is_completed'] as bool? ?? false,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      completedBy: json['completed_by'] as int?,
      completedByName: json['completed_by_name'] as String? ??
          json['completer']?['name'] as String?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        bookingItemId,
        poojaId,
        poojaName,
        deityId,
        beneficiaryName,
        scheduledDate,
        isCompleted,
        completedAt,
      ];
}

class DailyPoojaStatsModel extends Equatable {
  final int total;
  final int completed;
  final int pending;

  const DailyPoojaStatsModel({
    required this.total,
    required this.completed,
    required this.pending,
  });

  factory DailyPoojaStatsModel.fromJson(Map<String, dynamic> json) {
    return DailyPoojaStatsModel(
      total: json['total'] as int? ?? 0,
      completed: json['completed'] as int? ?? 0,
      pending: json['pending'] as int? ?? 0,
    );
  }

  double get progress => total > 0 ? completed / total : 0.0;

  @override
  List<Object?> get props => [total, completed, pending];
}

// Grouped schedule for display
class PoojaGroup extends Equatable {
  final String poojaName;
  final int poojaId;
  final List<DeityGroup> deityGroups;

  const PoojaGroup({
    required this.poojaName,
    required this.poojaId,
    required this.deityGroups,
  });

  int get totalCount =>
      deityGroups.fold(0, (sum, g) => sum + g.schedules.length);

  int get completedCount => deityGroups.fold(
        0,
        (sum, g) => sum + g.schedules.where((s) => s.isCompleted).length,
      );

  bool get isAllCompleted => completedCount == totalCount;

  @override
  List<Object?> get props => [poojaName, poojaId, deityGroups];
}

class DeityGroup extends Equatable {
  final String? deityName;
  final int? deityId;
  final List<DailyPoojaScheduleModel> schedules;

  const DeityGroup({
    this.deityName,
    this.deityId,
    required this.schedules,
  });

  bool get isAllCompleted => schedules.every((s) => s.isCompleted);

  int get pendingCount => schedules.where((s) => !s.isCompleted).length;

  @override
  List<Object?> get props => [deityName, deityId, schedules];
}
