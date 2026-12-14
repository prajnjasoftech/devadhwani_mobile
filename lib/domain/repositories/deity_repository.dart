import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/deity_detail_model.dart';
import '../../data/models/paginated_response.dart';

abstract class DeityRepository {
  Future<Either<Failure, PaginatedResponse<DeityDetailModel>>> getDeities({
    int page = 1,
    String? search,
    DeityType? deityType,
  });

  Future<Either<Failure, DeityDetailModel>> getDeity(int id);

  Future<Either<Failure, DeityDetailModel>> createDeity(DeityRequest request);

  Future<Either<Failure, DeityDetailModel>> updateDeity(
    int id,
    DeityRequest request,
  );

  Future<Either<Failure, void>> deleteDeity(int id);
}
