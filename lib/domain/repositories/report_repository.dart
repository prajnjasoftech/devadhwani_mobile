import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/report_model.dart';

abstract class ReportRepository {
  Future<Either<Failure, DailyReportModel>> getDailyReport({DateTime? date});
}
