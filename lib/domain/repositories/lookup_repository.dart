import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/lookup_models.dart';

abstract class LookupRepository {
  Future<Either<Failure, List<DeityModel>>> getDeities();
  Future<Either<Failure, List<PoojaModel>>> getPoojas();
  Future<Either<Failure, List<NakshatraModel>>> getNakshatras();
  Future<Either<Failure, List<AccountModel>>> getAccounts();
}
