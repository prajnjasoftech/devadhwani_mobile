import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/devotee_repository.dart';
import '../datasources/remote/devotee_remote_datasource.dart';
import '../models/devotee_model.dart';
import '../models/paginated_response.dart';

class DevoteeRepositoryImpl implements DevoteeRepository {
  final DevoteeRemoteDataSource _remoteDataSource;

  DevoteeRepositoryImpl({required DevoteeRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, PaginatedResponse<DevoteeModel>>> getDevotees({
    int page = 1,
    int perPage = 20,
    String? search,
  }) {
    return _remoteDataSource.getDevotees(
      page: page,
      perPage: perPage,
      search: search,
    );
  }

  @override
  Future<Either<Failure, DevoteeModel>> getDevotee(int id) {
    return _remoteDataSource.getDevotee(id);
  }

  @override
  Future<Either<Failure, DevoteeModel>> createDevotee(CreateDevoteeRequest request) {
    return _remoteDataSource.createDevotee(request);
  }

  @override
  Future<Either<Failure, DevoteeModel>> updateDevotee(int id, CreateDevoteeRequest request) {
    return _remoteDataSource.updateDevotee(id, request);
  }

  @override
  Future<Either<Failure, void>> deleteDevotee(int id) {
    return _remoteDataSource.deleteDevotee(id);
  }

  @override
  Future<Either<Failure, List<DevoteeModel>>> searchDevotees(String query) {
    return _remoteDataSource.searchDevotees(query);
  }
}
