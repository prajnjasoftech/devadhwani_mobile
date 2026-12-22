import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/expense_model.dart';
import '../../models/paginated_response.dart';
import '../../models/spend_shared.dart';

/// Expenses and expense categories: the API behind the web Expenses and
/// Expense Categories screens.
abstract class ExpenseRemoteDataSource {
  Future<Either<Failure, PaginatedResponse<ExpenseModel>>> getExpenses({
    int page = 1,
    ExpenseFilters filters = const ExpenseFilters(),
  });
  Future<Either<Failure, SpendStats>> getStats();
  Future<Either<Failure, ExpenseModel>> getExpense(int id);
  Future<Either<Failure, ExpenseModel>> createExpense(ExpenseRequest request);
  Future<Either<Failure, ExpenseModel>> updateExpense(
    int id,
    ExpenseRequest request,
  );
  Future<Either<Failure, ExpenseModel>> addPayment(
    int id,
    SpendPaymentRequest request,
  );

  Future<Either<Failure, PaginatedResponse<NamedLookup>>> getCategories({
    int page = 1,
    String? search,
  });
  Future<Either<Failure, List<NamedLookup>>> getActiveCategories();
  Future<Either<Failure, NamedLookup>> getCategory(int id);
  Future<Either<Failure, NamedLookup>> createCategory(
    String name,
    String? description,
  );
  Future<Either<Failure, NamedLookup>> updateCategory(
    int id,
    String name,
    String? description,
  );
  Future<Either<Failure, NamedLookup>> setCategoryActive(int id, bool isActive);
}

class ExpenseRemoteDataSourceImpl implements ExpenseRemoteDataSource {
  final ApiClient _apiClient;

  ExpenseRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  static Map<String, dynamic> _data(dynamic json) {
    final map = json as Map<String, dynamic>;
    return (map['data'] ?? map) as Map<String, dynamic>;
  }

  @override
  Future<Either<Failure, PaginatedResponse<ExpenseModel>>> getExpenses({
    int page = 1,
    ExpenseFilters filters = const ExpenseFilters(),
  }) {
    return _apiClient.get(
      path: ApiConfig.expenses,
      queryParameters: {'page': page, ...filters.toQuery()},
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        ExpenseModel.fromJson,
      ),
    );
  }

  @override
  Future<Either<Failure, SpendStats>> getStats() {
    return _apiClient.get(
      path: ApiConfig.expenseStats,
      fromJson: (json) => SpendStats.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<Either<Failure, ExpenseModel>> getExpense(int id) {
    return _apiClient.get(
      path: ApiConfig.expense(id),
      fromJson: (json) => ExpenseModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, ExpenseModel>> createExpense(ExpenseRequest request) {
    return _apiClient.post(
      path: ApiConfig.expenses,
      data: request.toJson(),
      fromJson: (json) => ExpenseModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, ExpenseModel>> updateExpense(
    int id,
    ExpenseRequest request,
  ) {
    return _apiClient.put(
      path: ApiConfig.expense(id),
      data: request.toJson(),
      fromJson: (json) => ExpenseModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, ExpenseModel>> addPayment(
    int id,
    SpendPaymentRequest request,
  ) {
    return _apiClient.post(
      path: ApiConfig.expensePayment(id),
      data: request.toJson(),
      fromJson: (json) => ExpenseModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, PaginatedResponse<NamedLookup>>> getCategories({
    int page = 1,
    String? search,
  }) {
    return _apiClient.get(
      path: ApiConfig.expenseCategories,
      queryParameters: {
        'page': page,
        if (search != null && search.isNotEmpty) 'search': search,
      },
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        NamedLookup.fromJson,
      ),
    );
  }

  @override
  Future<Either<Failure, List<NamedLookup>>> getActiveCategories() {
    return _apiClient.get(
      path: ApiConfig.expenseCategoriesAll,
      fromJson: (json) {
        final items = json is Map<String, dynamic>
            ? json['data'] as List<dynamic>? ?? const []
            : json as List<dynamic>;
        return items
            .map((e) => NamedLookup.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<Either<Failure, NamedLookup>> getCategory(int id) {
    return _apiClient.get(
      path: ApiConfig.expenseCategory(id),
      fromJson: (json) => NamedLookup.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, NamedLookup>> createCategory(
    String name,
    String? description,
  ) {
    return _apiClient.post(
      path: ApiConfig.expenseCategories,
      data: {'name': name, 'description': description},
      fromJson: (json) => NamedLookup.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, NamedLookup>> updateCategory(
    int id,
    String name,
    String? description,
  ) {
    return _apiClient.put(
      path: ApiConfig.expenseCategory(id),
      data: {'name': name, 'description': description},
      fromJson: (json) => NamedLookup.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, NamedLookup>> setCategoryActive(int id, bool isActive) {
    return _apiClient.put(
      path: ApiConfig.expenseCategory(id),
      data: {'is_active': isActive},
      fromJson: (json) => NamedLookup.fromJson(_data(json)),
    );
  }
}
