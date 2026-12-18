import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/paginated_response.dart';
import '../../data/models/pooja_detail_model.dart';

abstract class PoojaRepository {
  Future<Either<Failure, PaginatedResponse<PoojaDetailModel>>> getPoojas({
    int page = 1,
    String? search,
    int? deityId,
    PoojaFrequency? frequency,
  });

  Future<Either<Failure, PoojaDetailModel>> getPooja(int id);

  Future<Either<Failure, PoojaDetailModel>> createPooja(PoojaRequest request);

  Future<Either<Failure, PoojaDetailModel>> updatePooja(
    int id,
    PoojaRequest request,
  );

  Future<Either<Failure, void>> deletePooja(int id);
}
