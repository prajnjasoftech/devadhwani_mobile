import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/daily_pooja_repository.dart';
import '../datasources/remote/daily_pooja_remote_datasource.dart';
import '../models/daily_pooja_model.dart';

class DailyPoojaRepositoryImpl implements DailyPoojaRepository {
  final DailyPoojaRemoteDataSource _remoteDataSource;

  DailyPoojaRepositoryImpl({
    required DailyPoojaRemoteDataSource remoteDataSource,
  }) : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, List<DailyPoojaScheduleModel>>> getSchedules({
    required String date,
  }) async {
    return _remoteDataSource.getSchedules(date: date);
  }

  @override
  Future<Either<Failure, DailyPoojaScheduleModel>> completePooja(int id) async {
    return _remoteDataSource.completePooja(id);
  }

  @override
  Future<Either<Failure, List<DailyPoojaScheduleModel>>> batchComplete(
    List<int> ids,
  ) async {
    return _remoteDataSource.batchComplete(ids);
  }
}
