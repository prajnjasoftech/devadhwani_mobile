import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/expense_repository.dart';
import '../datasources/remote/expense_remote_datasource.dart';
import '../models/expense_model.dart';
import '../models/paginated_response.dart';
import '../models/spend_shared.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  final ExpenseRemoteDataSource _remote;

  ExpenseRepositoryImpl({required ExpenseRemoteDataSource remoteDataSource})
      : _remote = remoteDataSource;

  @override
  Future<Either<Failure, PaginatedResponse<ExpenseModel>>> getExpenses({
    int page = 1,
    ExpenseFilters filters = const ExpenseFilters(),
  }) =>
      _remote.getExpenses(page: page, filters: filters);

  @override
  Future<Either<Failure, SpendStats>> getStats() => _remote.getStats();

  @override
  Future<Either<Failure, ExpenseModel>> getExpense(int id) =>
      _remote.getExpense(id);

  @override
  Future<Either<Failure, ExpenseModel>> createExpense(ExpenseRequest request) =>
      _remote.createExpense(request);

  @override
  Future<Either<Failure, ExpenseModel>> updateExpense(
    int id,
    ExpenseRequest request,
  ) =>
      _remote.updateExpense(id, request);

  @override
  Future<Either<Failure, ExpenseModel>> addPayment(
    int id,
    SpendPaymentRequest request,
  ) =>
      _remote.addPayment(id, request);

  @override
  Future<Either<Failure, PaginatedResponse<NamedLookup>>> getCategories({
    int page = 1,
    String? search,
  }) =>
      _remote.getCategories(page: page, search: search);

  @override
  Future<Either<Failure, List<NamedLookup>>> getActiveCategories() =>
      _remote.getActiveCategories();

  @override
  Future<Either<Failure, NamedLookup>> getCategory(int id) =>
      _remote.getCategory(id);

  @override
  Future<Either<Failure, NamedLookup>> createCategory(
    String name,
    String? description,
  ) =>
      _remote.createCategory(name, description);

  @override
  Future<Either<Failure, NamedLookup>> updateCategory(
    int id,
    String name,
    String? description,
  ) =>
      _remote.updateCategory(id, name, description);

  @override
  Future<Either<Failure, NamedLookup>> setCategoryActive(
    int id,
    bool isActive,
  ) =>
      _remote.setCategoryActive(id, isActive);
}
