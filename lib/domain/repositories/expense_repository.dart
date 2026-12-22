import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/paginated_response.dart';
import '../../data/models/spend_shared.dart';

abstract class ExpenseRepository {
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
