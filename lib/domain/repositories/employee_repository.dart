import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/employee_model.dart';
import '../../data/models/paginated_response.dart';
import '../../data/models/spend_shared.dart';

abstract class EmployeeRepository {
  Future<Either<Failure, PaginatedResponse<EmployeeModel>>> getEmployees({
    int page = 1,
    String? search,
  });
  Future<Either<Failure, EmployeeStats>> getStats();

  /// Active employees for dropdowns, named "CODE - Name".
  Future<Either<Failure, List<NamedLookup>>> getActiveEmployees();

  /// Roles an employee's login can be given.
  Future<Either<Failure, List<NamedLookup>>> getRoles();
  Future<Either<Failure, EmployeeModel>> getEmployee(int id);
  Future<Either<Failure, EmployeeModel>> createEmployee(EmployeeRequest request);
  Future<Either<Failure, EmployeeModel>> updateEmployee(
    int id,
    EmployeeRequest request,
  );
  Future<Either<Failure, EmployeeModel>> setEmployeeActive(
    int id,
    bool isActive,
  );

  Future<Either<Failure, PaginatedResponse<EmployeeSalaryModel>>> getSalaries({
    int page = 1,
    required SalaryFilters filters,
  });

  /// Creates pending salaries for every active employee who has none for
  /// [month]. Returns the server's summary message.
  Future<Either<Failure, String>> generateSalaries(DateTime month);
  Future<Either<Failure, EmployeeSalaryModel>> paySalary(
    int id,
    SalaryPaymentRequest request,
  );

  Future<Either<Failure, PaginatedResponse<EmployeePaymentModel>>> getPayments({
    int page = 1,
    EmployeePaymentFilters filters = const EmployeePaymentFilters(),
  });
  Future<Either<Failure, EmployeePaymentStats>> getPaymentStats();
  Future<Either<Failure, EmployeePaymentModel>> getPayment(int id);
  Future<Either<Failure, EmployeePaymentModel>> createPayment(
    EmployeePaymentRequest request,
  );
  Future<Either<Failure, EmployeePaymentModel>> updatePayment(
    int id,
    EmployeePaymentRequest request,
  );
  Future<Either<Failure, Unit>> deletePayment(int id);
}
