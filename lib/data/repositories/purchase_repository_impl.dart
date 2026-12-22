import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/purchase_repository.dart';
import '../datasources/remote/purchase_remote_datasource.dart';
import '../models/paginated_response.dart';
import '../models/purchase_model.dart';
import '../models/spend_shared.dart';

class PurchaseRepositoryImpl implements PurchaseRepository {
  final PurchaseRemoteDataSource _remote;

  PurchaseRepositoryImpl({required PurchaseRemoteDataSource remoteDataSource})
      : _remote = remoteDataSource;

  @override
  Future<Either<Failure, PaginatedResponse<PurchaseModel>>> getPurchases({
    int page = 1,
    PurchaseFilters filters = const PurchaseFilters(),
  }) =>
      _remote.getPurchases(page: page, filters: filters);

  @override
  Future<Either<Failure, SpendStats>> getStats() => _remote.getStats();

  @override
  Future<Either<Failure, PurchaseModel>> getPurchase(int id) =>
      _remote.getPurchase(id);

  @override
  Future<Either<Failure, PurchaseModel>> createPurchase(
    PurchaseRequest request,
  ) =>
      _remote.createPurchase(request);

  @override
  Future<Either<Failure, PurchaseModel>> updatePurchase(
    int id,
    PurchaseRequest request,
  ) =>
      _remote.updatePurchase(id, request);

  @override
  Future<Either<Failure, PurchaseModel>> addPayment(
    int id,
    SpendPaymentRequest request,
  ) =>
      _remote.addPayment(id, request);

  @override
  Future<Either<Failure, PaginatedResponse<VendorModel>>> getVendors({
    int page = 1,
    String? search,
  }) =>
      _remote.getVendors(page: page, search: search);

  @override
  Future<Either<Failure, List<VendorModel>>> getActiveVendors() =>
      _remote.getActiveVendors();

  @override
  Future<Either<Failure, VendorModel>> getVendor(int id) =>
      _remote.getVendor(id);

  @override
  Future<Either<Failure, VendorModel>> createVendor(VendorRequest request) =>
      _remote.createVendor(request);

  @override
  Future<Either<Failure, VendorModel>> updateVendor(
    int id,
    VendorRequest request,
  ) =>
      _remote.updateVendor(id, request);

  @override
  Future<Either<Failure, VendorModel>> setVendorActive(int id, bool isActive) =>
      _remote.setVendorActive(id, isActive);

  @override
  Future<Either<Failure, List<NamedLookup>>> getActiveCategories() =>
      _remote.getActiveCategories();

  @override
  Future<Either<Failure, NamedLookup>> createCategory(String name) =>
      _remote.createCategory(name);

  @override
  Future<Either<Failure, List<NamedLookup>>> getActivePurposes() =>
      _remote.getActivePurposes();

  @override
  Future<Either<Failure, NamedLookup>> createPurpose(String name) =>
      _remote.createPurpose(name);
}
