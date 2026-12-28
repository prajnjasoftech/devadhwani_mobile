import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/employee_repository.dart';
import '../datasources/remote/employee_remote_datasource.dart';
import '../models/employee_model.dart';
import '../models/paginated_response.dart';
import '../models/spend_shared.dart';

class EmployeeRepositoryImpl implements EmployeeRepository {
  final EmployeeRemoteDataSource _remote;

  EmployeeRepositoryImpl({required EmployeeRemoteDataSource remoteDataSource})
      : _remote = remoteDataSource;

  @override
  Future<Either<Failure, PaginatedResponse<EmployeeModel>>> getEmployees({
    int page = 1,
    String? search,
  }) =>
      _remote.getEmployees(page: page, search: search);

  @override
  Future<Either<Failure, EmployeeStats>> getStats() => _remote.getStats();

  @override
  Future<Either<Failure, List<NamedLookup>>> getActiveEmployees() =>
      _remote.getActiveEmployees();

  @override
  Future<Either<Failure, List<NamedLookup>>> getRoles() => _remote.getRoles();

  @override
  Future<Either<Failure, EmployeeModel>> getEmployee(int id) =>
      _remote.getEmployee(id);

  @override
  Future<Either<Failure, EmployeeModel>> createEmployee(
    EmployeeRequest request,
  ) =>
      _remote.createEmployee(request);

  @override
  Future<Either<Failure, EmployeeModel>> updateEmployee(
    int id,
    EmployeeRequest request,
  ) =>
      _remote.updateEmployee(id, request);

  @override
  Future<Either<Failure, EmployeeModel>> setEmployeeActive(
    int id,
    bool isActive,
  ) =>
      _remote.setEmployeeActive(id, isActive);

  @override
  Future<Either<Failure, PaginatedResponse<EmployeeSalaryModel>>> getSalaries({
    int page = 1,
    required SalaryFilters filters,
  }) =>
      _remote.getSalaries(page: page, filters: filters);

  @override
  Future<Either<Failure, String>> generateSalaries(DateTime month) =>
      _remote.generateSalaries(month);

  @override
  Future<Either<Failure, EmployeeSalaryModel>> paySalary(
    int id,
    SalaryPaymentRequest request,
  ) =>
      _remote.paySalary(id, request);

  @override
  Future<Either<Failure, PaginatedResponse<EmployeePaymentModel>>> getPayments({
    int page = 1,
    EmployeePaymentFilters filters = const EmployeePaymentFilters(),
  }) =>
      _remote.getPayments(page: page, filters: filters);

  @override
  Future<Either<Failure, EmployeePaymentStats>> getPaymentStats() =>
      _remote.getPaymentStats();

  @override
  Future<Either<Failure, EmployeePaymentModel>> getPayment(int id) =>
      _remote.getPayment(id);

  @override
  Future<Either<Failure, EmployeePaymentModel>> createPayment(
    EmployeePaymentRequest request,
  ) =>
      _remote.createPayment(request);

  @override
  Future<Either<Failure, EmployeePaymentModel>> updatePayment(
    int id,
    EmployeePaymentRequest request,
  ) =>
      _remote.updatePayment(id, request);

  @override
  Future<Either<Failure, Unit>> deletePayment(int id) =>
      _remote.deletePayment(id);
}
