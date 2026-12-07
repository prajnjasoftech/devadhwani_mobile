import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/paginated_response.dart';
import '../../data/models/purchase_model.dart';

abstract class PurchaseRepository {
  Future<Either<Failure, PaginatedResponse<PurchaseModel>>> getPurchases({int page = 1});
  Future<Either<Failure, PurchaseModel>> getPurchase(int id);
  Future<Either<Failure, PurchaseModel>> createPurchase(CreatePurchaseRequest request);
  Future<Either<Failure, List<VendorModel>>> getVendors();
  Future<Either<Failure, List<PurchaseCategoryModel>>> getCategories();
  Future<Either<Failure, List<PurchasePurposeModel>>> getPurposes();
}
