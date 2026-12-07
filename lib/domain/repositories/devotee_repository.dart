import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/devotee_model.dart';
import '../../data/models/paginated_response.dart';

abstract class DevoteeRepository {
  Future<Either<Failure, PaginatedResponse<DevoteeModel>>> getDevotees({
    int page = 1,
    int perPage = 20,
    String? search,
  });

  Future<Either<Failure, DevoteeModel>> getDevotee(int id);

  Future<Either<Failure, DevoteeModel>> createDevotee(CreateDevoteeRequest request);

  Future<Either<Failure, DevoteeModel>> updateDevotee(int id, CreateDevoteeRequest request);

  Future<Either<Failure, void>> deleteDevotee(int id);

  Future<Either<Failure, List<DevoteeModel>>> searchDevotees(String query);
}
