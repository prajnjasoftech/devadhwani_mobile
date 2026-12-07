import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/paginated_response.dart';

abstract class ExpenseRepository {
  Future<Either<Failure, PaginatedResponse<ExpenseModel>>> getExpenses({int page = 1});
  Future<Either<Failure, ExpenseModel>> getExpense(int id);
  Future<Either<Failure, ExpenseModel>> createExpense(CreateExpenseRequest request);
  Future<Either<Failure, List<ExpenseCategoryModel>>> getCategories();
}
