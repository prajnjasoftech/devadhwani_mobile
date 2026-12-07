import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/paginated_response.dart';
import '../../models/purchase_model.dart';

abstract class PurchaseRemoteDataSource {
  Future<Either<Failure, PaginatedResponse<PurchaseModel>>> getPurchases({int page = 1});
  Future<Either<Failure, PurchaseModel>> getPurchase(int id);
  Future<Either<Failure, PurchaseModel>> createPurchase(CreatePurchaseRequest request);
  Future<Either<Failure, List<VendorModel>>> getVendors();
  Future<Either<Failure, List<PurchaseCategoryModel>>> getCategories();
  Future<Either<Failure, List<PurchasePurposeModel>>> getPurposes();
}

class PurchaseRemoteDataSourceImpl implements PurchaseRemoteDataSource {
  final ApiClient _apiClient;

  PurchaseRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, PaginatedResponse<PurchaseModel>>> getPurchases({int page = 1}) async {
    return _apiClient.get(
      path: ApiConfig.purchases,
      queryParameters: {'page': page},
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        (item) => PurchaseModel.fromJson(item),
      ),
    );
  }

  @override
  Future<Either<Failure, PurchaseModel>> getPurchase(int id) async {
    return _apiClient.get(
      path: ApiConfig.purchase(id),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final purchaseData = data['data'] ?? data;
        return PurchaseModel.fromJson(purchaseData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, PurchaseModel>> createPurchase(CreatePurchaseRequest request) async {
    return _apiClient.post(
      path: ApiConfig.purchases,
      data: request.toJson(),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final purchaseData = data['data'] ?? data;
        return PurchaseModel.fromJson(purchaseData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, List<VendorModel>>> getVendors() async {
    return _apiClient.get(
      path: ApiConfig.vendors,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? json as List<dynamic>;
        return items
            .map((item) => VendorModel.fromJson(item as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<Either<Failure, List<PurchaseCategoryModel>>> getCategories() async {
    return _apiClient.get(
      path: ApiConfig.purchaseCategories,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? json as List<dynamic>;
        return items
            .map((item) => PurchaseCategoryModel.fromJson(item as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<Either<Failure, List<PurchasePurposeModel>>> getPurposes() async {
    return _apiClient.get(
      path: ApiConfig.purchasePurposes,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? json as List<dynamic>;
        return items
            .map((item) => PurchasePurposeModel.fromJson(item as Map<String, dynamic>))
            .toList();
      },
    );
  }
}
