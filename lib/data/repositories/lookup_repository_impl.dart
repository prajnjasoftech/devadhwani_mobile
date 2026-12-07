import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/lookup_repository.dart';
import '../datasources/remote/lookup_remote_datasource.dart';
import '../models/lookup_models.dart';

class LookupRepositoryImpl implements LookupRepository {
  final LookupRemoteDataSource _remoteDataSource;

  LookupRepositoryImpl({required LookupRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, List<DeityModel>>> getDeities() async {
    return _remoteDataSource.getDeities();
  }

  @override
  Future<Either<Failure, List<PoojaModel>>> getPoojas() async {
    return _remoteDataSource.getPoojas();
  }

  @override
  Future<Either<Failure, List<NakshatraModel>>> getNakshatras() async {
    return _remoteDataSource.getNakshatras();
  }

  @override
  Future<Either<Failure, List<AccountModel>>> getAccounts() async {
    return _remoteDataSource.getAccounts();
  }
}
