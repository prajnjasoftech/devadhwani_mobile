import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/report_repository.dart';
import '../datasources/remote/report_remote_datasource.dart';
import '../models/report_model.dart';

class ReportRepositoryImpl implements ReportRepository {
  final ReportRemoteDataSource _remoteDataSource;

  ReportRepositoryImpl({required ReportRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, DailyReportModel>> getDailyReport({DateTime? date}) {
    return _remoteDataSource.getDailyReport(date: date);
  }
}
