import 'package:intl/intl.dart';

import '../../../data/models/daily_pooja_model.dart';
import '../esc_pos_generator.dart';

/// Generates daily pooja list for priests
class DailyPoojaListReceipt {
  final List<DailyPoojaScheduleModel> schedules;
  final List<PoojaGroup> groups;
  final DailyPoojaStatsModel stats;
  final DateTime date;
  final String templeName;

  DailyPoojaListReceipt({
    required this.schedules,
    required this.groups,
    required this.stats,
    required this.date,
    required this.templeName,
  });

  List<int> generate() {
    final gen = EscPosGenerator(paperWidth: 48);
    final dateFormat = DateFormat('dd-MM-yyyy (EEEE)');
    final timeFormat = DateFormat('hh:mm a');

    gen.initialize();

    // Header
    gen.header(templeName);
    gen.hr(char: '=');

    // Title
    gen.subheader('DAILY POOJA SCHEDULE');
    gen.align(TextAlign.center).textLn(dateFormat.format(date));
    gen.align(TextAlign.left);
    gen.hr();

    // Summary
    gen.row('Total Poojas', stats.total.toString());
    gen.row('Pending', stats.pending.toString());
    gen.row('Completed', stats.completed.toString());
    gen.hr(char: '=');
    gen.emptyLine();

    // Print each group
    int serialNo = 1;
    for (final group in groups) {
      gen.bold(true);
      gen.textLn('${group.poojaName} (${group.totalCount})');
      gen.bold(false);
      gen.hr(char: '-');

      for (final deityGroup in group.deityGroups) {
        // Print deity name if present
        if (deityGroup.deityName != null) {
          gen.textLn('  [${deityGroup.deityName}]');
        }

        for (final schedule in deityGroup.schedules) {
          // Status indicator
          final statusIcon = schedule.isCompleted ? '[X]' : '[ ]';

          // Devotee info
          gen.text('$serialNo. $statusIcon ');
          gen.textLn(schedule.beneficiaryName);

          // Nakshatra
          if (schedule.nakshathra != null) {
            gen.textLn('   Nakshatra: ${schedule.nakshathra}');
          }

          // Gotra
          if (schedule.gotra != null) {
            gen.textLn('   Gotra: ${schedule.gotra}');
          }

          // Booking number
          if (schedule.bookingReference != null) {
            gen.textLn('   Booking: ${schedule.bookingReference}');
          }

          gen.emptyLine();
          serialNo++;
        }
      }

      gen.emptyLine();
    }

    gen.hr(char: '=');

    // Footer
    gen.align(TextAlign.center);
    gen.textLn('Printed: ${timeFormat.format(DateTime.now())}');
    gen.align(TextAlign.left);

    gen.emptyLine(3);
    gen.partialCut();

    return gen.build();
  }
}

/// Generates a summary-only version (without details)
class DailyPoojaSummaryReceipt {
  final Map<String, int> poojaCounts;
  final DateTime date;
  final String templeName;
  final int totalPending;
  final int totalCompleted;

  DailyPoojaSummaryReceipt({
    required this.poojaCounts,
    required this.date,
    required this.templeName,
    required this.totalPending,
    required this.totalCompleted,
  });

  List<int> generate() {
    final gen = EscPosGenerator(paperWidth: 48);
    final dateFormat = DateFormat('dd-MM-yyyy');

    gen.initialize();

    // Header
    gen.header(templeName);
    gen.hr(char: '=');

    gen.subheader('DAILY SUMMARY');
    gen.align(TextAlign.center).textLn(dateFormat.format(date));
    gen.align(TextAlign.left);
    gen.hr();

    // Counts
    for (final entry in poojaCounts.entries) {
      gen.row(entry.key, entry.value.toString());
    }

    gen.hr();
    gen.bold(true);
    gen.row('Total', (totalPending + totalCompleted).toString());
    gen.row('Pending', totalPending.toString());
    gen.row('Completed', totalCompleted.toString());
    gen.bold(false);

    gen.emptyLine(3);
    gen.partialCut();

    return gen.build();
  }
}
