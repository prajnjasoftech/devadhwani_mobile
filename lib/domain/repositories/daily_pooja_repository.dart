import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/daily_pooja_model.dart';

abstract class DailyPoojaRepository {
  Future<Either<Failure, List<DailyPoojaScheduleModel>>> getSchedules({
    required String date,
  });

  Future<Either<Failure, DailyPoojaScheduleModel>> completePooja(int id);

  Future<Either<Failure, List<DailyPoojaScheduleModel>>> batchComplete(
    List<int> ids,
  );
}
