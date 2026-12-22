import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/paginated_response.dart';
import '../../models/purchase_model.dart';
import '../../models/spend_shared.dart';

/// Purchases, vendors, purchase categories and purposes: the API behind
/// the web Purchases and Vendor Management screens.
abstract class PurchaseRemoteDataSource {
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

class PurchaseRemoteDataSourceImpl implements PurchaseRemoteDataSource {
  final ApiClient _apiClient;

  PurchaseRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  static Map<String, dynamic> _data(dynamic json) {
    final map = json as Map<String, dynamic>;
    return (map['data'] ?? map) as Map<String, dynamic>;
  }

  static List<T> _list<T>(
    dynamic json,
    T Function(Map<String, dynamic>) parse,
  ) {
    final items = json is Map<String, dynamic>
        ? json['data'] as List<dynamic>? ?? const []
        : json as List<dynamic>;
    return items.map((e) => parse(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<Either<Failure, PaginatedResponse<PurchaseModel>>> getPurchases({
    int page = 1,
    PurchaseFilters filters = const PurchaseFilters(),
  }) {
    return _apiClient.get(
      path: ApiConfig.purchases,
      queryParameters: {'page': page, ...filters.toQuery()},
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        PurchaseModel.fromJson,
      ),
    );
  }

  @override
  Future<Either<Failure, SpendStats>> getStats() {
    return _apiClient.get(
      path: ApiConfig.purchaseStats,
      fromJson: (json) => SpendStats.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<Either<Failure, PurchaseModel>> getPurchase(int id) {
    return _apiClient.get(
      path: ApiConfig.purchase(id),
      fromJson: (json) => PurchaseModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, PurchaseModel>> createPurchase(PurchaseRequest request) {
    return _apiClient.post(
      path: ApiConfig.purchases,
      data: request.toJson(),
      fromJson: (json) => PurchaseModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, PurchaseModel>> updatePurchase(
    int id,
    PurchaseRequest request,
  ) {
    return _apiClient.put(
      path: ApiConfig.purchase(id),
      data: request.toJson(),
      fromJson: (json) => PurchaseModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, PurchaseModel>> addPayment(
    int id,
    SpendPaymentRequest request,
  ) {
    return _apiClient.post(
      path: ApiConfig.purchasePayment(id),
      data: request.toJson(),
      fromJson: (json) => PurchaseModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, PaginatedResponse<VendorModel>>> getVendors({
    int page = 1,
    String? search,
  }) {
    return _apiClient.get(
      path: ApiConfig.vendors,
      queryParameters: {
        'page': page,
        if (search != null && search.isNotEmpty) 'search': search,
      },
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        VendorModel.fromJson,
      ),
    );
  }

  @override
  Future<Either<Failure, List<VendorModel>>> getActiveVendors() {
    return _apiClient.get(
      path: ApiConfig.vendorsAll,
      fromJson: (json) => _list(json, VendorModel.fromJson),
    );
  }

  @override
  Future<Either<Failure, VendorModel>> getVendor(int id) {
    return _apiClient.get(
      path: ApiConfig.vendor(id),
      fromJson: (json) => VendorModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, VendorModel>> createVendor(VendorRequest request) {
    return _apiClient.post(
      path: ApiConfig.vendors,
      data: request.toJson(),
      fromJson: (json) => VendorModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, VendorModel>> updateVendor(
    int id,
    VendorRequest request,
  ) {
    return _apiClient.put(
      path: ApiConfig.vendor(id),
      data: request.toJson(),
      fromJson: (json) => VendorModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, VendorModel>> setVendorActive(int id, bool isActive) {
    return _apiClient.put(
      path: ApiConfig.vendor(id),
      data: {'is_active': isActive},
      fromJson: (json) => VendorModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, List<NamedLookup>>> getActiveCategories() {
    return _apiClient.get(
      path: ApiConfig.purchaseCategoriesAll,
      fromJson: (json) => _list(json, NamedLookup.fromJson),
    );
  }

  @override
  Future<Either<Failure, NamedLookup>> createCategory(String name) {
    return _apiClient.post(
      path: ApiConfig.purchaseCategories,
      data: {'name': name},
      fromJson: (json) => NamedLookup.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, List<NamedLookup>>> getActivePurposes() {
    return _apiClient.get(
      path: ApiConfig.purchasePurposesAll,
      fromJson: (json) => _list(json, NamedLookup.fromJson),
    );
  }

  @override
  Future<Either<Failure, NamedLookup>> createPurpose(String name) {
    return _apiClient.post(
      path: ApiConfig.purchasePurposes,
      data: {'name': name},
      fromJson: (json) => NamedLookup.fromJson(_data(json)),
    );
  }
}
