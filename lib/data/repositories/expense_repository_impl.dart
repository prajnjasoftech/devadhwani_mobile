import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/expense_repository.dart';
import '../datasources/remote/expense_remote_datasource.dart';
import '../models/expense_model.dart';
import '../models/paginated_response.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  final ExpenseRemoteDataSource _remoteDataSource;

  ExpenseRepositoryImpl({required ExpenseRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, PaginatedResponse<ExpenseModel>>> getExpenses({int page = 1}) {
    return _remoteDataSource.getExpenses(page: page);
  }

  @override
  Future<Either<Failure, ExpenseModel>> getExpense(int id) {
    return _remoteDataSource.getExpense(id);
  }

  @override
  Future<Either<Failure, ExpenseModel>> createExpense(CreateExpenseRequest request) {
    return _remoteDataSource.createExpense(request);
  }

  @override
  Future<Either<Failure, List<ExpenseCategoryModel>>> getCategories() {
    return _remoteDataSource.getCategories();
  }
}
