import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/expense_model.dart';
import '../../models/paginated_response.dart';

abstract class ExpenseRemoteDataSource {
  Future<Either<Failure, PaginatedResponse<ExpenseModel>>> getExpenses({int page = 1});
  Future<Either<Failure, ExpenseModel>> getExpense(int id);
  Future<Either<Failure, ExpenseModel>> createExpense(CreateExpenseRequest request);
  Future<Either<Failure, List<ExpenseCategoryModel>>> getCategories();
}

class ExpenseRemoteDataSourceImpl implements ExpenseRemoteDataSource {
  final ApiClient _apiClient;

  ExpenseRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, PaginatedResponse<ExpenseModel>>> getExpenses({int page = 1}) async {
    return _apiClient.get(
      path: ApiConfig.expenses,
      queryParameters: {'page': page},
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        (item) => ExpenseModel.fromJson(item),
      ),
    );
  }

  @override
  Future<Either<Failure, ExpenseModel>> getExpense(int id) async {
    return _apiClient.get(
      path: ApiConfig.expense(id),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final expenseData = data['data'] ?? data;
        return ExpenseModel.fromJson(expenseData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, ExpenseModel>> createExpense(CreateExpenseRequest request) async {
    return _apiClient.post(
      path: ApiConfig.expenses,
      data: request.toJson(),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final expenseData = data['data'] ?? data;
        return ExpenseModel.fromJson(expenseData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, List<ExpenseCategoryModel>>> getCategories() async {
    return _apiClient.get(
      path: ApiConfig.expenseCategories,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? json as List<dynamic>;
        return items
            .map((item) => ExpenseCategoryModel.fromJson(item as Map<String, dynamic>))
            .toList();
      },
    );
  }
}
