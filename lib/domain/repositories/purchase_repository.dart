import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/paginated_response.dart';
import '../../data/models/purchase_model.dart';
import '../../data/models/spend_shared.dart';

abstract class PurchaseRepository {
  Future<Either<Failure, PaginatedResponse<PurchaseModel>>> getPurchases({
    int page = 1,
    PurchaseFilters filters = const PurchaseFilters(),
  });
  Future<Either<Failure, SpendStats>> getStats();
  Future<Either<Failure, PurchaseModel>> getPurchase(int id);
  Future<Either<Failure, PurchaseModel>> createPurchase(PurchaseRequest request);
  Future<Either<Failure, PurchaseModel>> updatePurchase(
    int id,
    PurchaseRequest request,
  );
  Future<Either<Failure, PurchaseModel>> addPayment(
    int id,
    SpendPaymentRequest request,
  );

  Future<Either<Failure, PaginatedResponse<VendorModel>>> getVendors({
    int page = 1,
    String? search,
  });
  Future<Either<Failure, List<VendorModel>>> getActiveVendors();
  Future<Either<Failure, VendorModel>> getVendor(int id);
  Future<Either<Failure, VendorModel>> createVendor(VendorRequest request);
  Future<Either<Failure, VendorModel>> updateVendor(int id, VendorRequest request);
  Future<Either<Failure, VendorModel>> setVendorActive(int id, bool isActive);

  Future<Either<Failure, List<NamedLookup>>> getActiveCategories();
  Future<Either<Failure, NamedLookup>> createCategory(String name);
  Future<Either<Failure, List<NamedLookup>>> getActivePurposes();
  Future<Either<Failure, NamedLookup>> createPurpose(String name);
}
