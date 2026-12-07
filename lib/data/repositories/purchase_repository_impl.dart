import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/purchase_repository.dart';
import '../datasources/remote/purchase_remote_datasource.dart';
import '../models/paginated_response.dart';
import '../models/purchase_model.dart';

class PurchaseRepositoryImpl implements PurchaseRepository {
  final PurchaseRemoteDataSource _remoteDataSource;

  PurchaseRepositoryImpl({required PurchaseRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, PaginatedResponse<PurchaseModel>>> getPurchases({int page = 1}) {
    return _remoteDataSource.getPurchases(page: page);
  }

  @override
  Future<Either<Failure, PurchaseModel>> getPurchase(int id) {
    return _remoteDataSource.getPurchase(id);
  }

  @override
  Future<Either<Failure, PurchaseModel>> createPurchase(CreatePurchaseRequest request) {
    return _remoteDataSource.createPurchase(request);
  }

  @override
  Future<Either<Failure, List<VendorModel>>> getVendors() {
    return _remoteDataSource.getVendors();
  }

  @override
  Future<Either<Failure, List<PurchaseCategoryModel>>> getCategories() {
    return _remoteDataSource.getCategories();
  }

  @override
  Future<Either<Failure, List<PurchasePurposeModel>>> getPurposes() {
    return _remoteDataSource.getPurposes();
  }
}
