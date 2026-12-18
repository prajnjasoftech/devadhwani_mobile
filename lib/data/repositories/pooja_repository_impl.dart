import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/pooja_repository.dart';
import '../datasources/remote/pooja_remote_datasource.dart';
import '../models/paginated_response.dart';
import '../models/pooja_detail_model.dart';

class PoojaRepositoryImpl implements PoojaRepository {
  final PoojaRemoteDataSource _remoteDataSource;

  PoojaRepositoryImpl({required PoojaRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, PaginatedResponse<PoojaDetailModel>>> getPoojas({
    int page = 1,
    String? search,
    int? deityId,
    PoojaFrequency? frequency,
  }) {
    return _remoteDataSource.getPoojas(
      page: page,
      search: search,
      deityId: deityId,
      frequency: frequency,
    );
  }

  @override
  Future<Either<Failure, PoojaDetailModel>> getPooja(int id) =>
      _remoteDataSource.getPooja(id);

  @override
  Future<Either<Failure, PoojaDetailModel>> createPooja(PoojaRequest request) =>
      _remoteDataSource.createPooja(request);

  @override
  Future<Either<Failure, PoojaDetailModel>> updatePooja(
    int id,
    PoojaRequest request,
  ) =>
      _remoteDataSource.updatePooja(id, request);

  @override
  Future<Either<Failure, void>> deletePooja(int id) =>
      _remoteDataSource.deletePooja(id);
}
