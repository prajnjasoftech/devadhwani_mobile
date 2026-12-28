import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/employee_model.dart';
import '../../models/paginated_response.dart';
import '../../models/spend_shared.dart';

/// Employees, monthly salaries and other employee payments: the API
/// behind the web Employee Management screens.
abstract class EmployeeRemoteDataSource {
  Future<Either<Failure, PaginatedResponse<EmployeeModel>>> getEmployees({
    int page = 1,
    String? search,
  });
  Future<Either<Failure, EmployeeStats>> getStats();
  Future<Either<Failure, List<NamedLookup>>> getActiveEmployees();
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

class EmployeeRemoteDataSourceImpl implements EmployeeRemoteDataSource {
  final ApiClient _apiClient;

  EmployeeRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  static Map<String, dynamic> _data(dynamic json) {
    final map = json as Map<String, dynamic>;
    return (map['data'] ?? map) as Map<String, dynamic>;
  }

  static List<NamedLookup> _lookups(
    dynamic json,
    String Function(Map<String, dynamic>) nameOf,
  ) {
    final items =
        (json as Map<String, dynamic>)['data'] as List<dynamic>? ?? const [];
    return items.cast<Map<String, dynamic>>().map((item) {
      return NamedLookup(id: toIntValue(item['id']), name: nameOf(item));
    }).toList();
  }

  @override
  Future<Either<Failure, PaginatedResponse<EmployeeModel>>> getEmployees({
    int page = 1,
    String? search,
  }) {
    return _apiClient.get(
      path: ApiConfig.employees,
      queryParameters: {
        'page': page,
        if (search != null && search.isNotEmpty) 'search': search,
      },
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        EmployeeModel.fromJson,
      ),
    );
  }

  @override
  Future<Either<Failure, EmployeeStats>> getStats() {
    return _apiClient.get(
      path: ApiConfig.employeeStats,
      fromJson: (json) => EmployeeStats.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, List<NamedLookup>>> getActiveEmployees() {
    return _apiClient.get(
      path: ApiConfig.employeesAll,
      fromJson: (json) => _lookups(
        json,
        (e) => '${e['employee_code']} - ${e['name']}',
      ),
    );
  }

  @override
  Future<Either<Failure, List<NamedLookup>>> getRoles() {
    return _apiClient.get(
      path: ApiConfig.rolesAll,
      fromJson: (json) => _lookups(json, (r) => '${r['role_name']}'),
    );
  }

  @override
  Future<Either<Failure, EmployeeModel>> getEmployee(int id) {
    return _apiClient.get(
      path: ApiConfig.employee(id),
      fromJson: (json) => EmployeeModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, EmployeeModel>> createEmployee(
    EmployeeRequest request,
  ) async {
    final result = await _apiClient.post(
      path: ApiConfig.employees,
      data: request.toJson(),
      fromJson: (json) => EmployeeModel.fromJson(_data(json)),
    );
    // The API doesn't check that the login number is free; a number that
    // already has a login fails as a plain server error.
    return result.leftMap(
      (failure) => request.appUserRoleId != null && failure.code == 500
          ? const ServerFailure(
              message: 'Could not add the employee. The contact number may '
                  'already belong to another app user.',
              code: 500,
            )
          : failure,
    );
  }

  @override
  Future<Either<Failure, EmployeeModel>> updateEmployee(
    int id,
    EmployeeRequest request,
  ) {
    return _apiClient.put(
      path: ApiConfig.employee(id),
      data: request.toJson(),
      fromJson: (json) => EmployeeModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, EmployeeModel>> setEmployeeActive(
    int id,
    bool isActive,
  ) {
    return _apiClient.put(
      path: ApiConfig.employee(id),
      data: {'is_active': isActive},
      fromJson: (json) => EmployeeModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, PaginatedResponse<EmployeeSalaryModel>>> getSalaries({
    int page = 1,
    required SalaryFilters filters,
  }) {
    return _apiClient.get(
      path: ApiConfig.employeeSalaries,
      queryParameters: {'page': page, ...filters.toQuery()},
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        EmployeeSalaryModel.fromJson,
      ),
    );
  }

  @override
  Future<Either<Failure, String>> generateSalaries(DateTime month) {
    return _apiClient.post(
      path: ApiConfig.employeeSalariesGenerate,
      data: {'month': apiMonthString(month)},
      fromJson: (json) =>
          (json as Map<String, dynamic>)['message']?.toString() ??
          'Salaries generated',
    );
  }

  @override
  Future<Either<Failure, EmployeeSalaryModel>> paySalary(
    int id,
    SalaryPaymentRequest request,
  ) {
    return _apiClient.post(
      path: ApiConfig.employeeSalaryPay(id),
      data: request.toJson(),
      fromJson: (json) => EmployeeSalaryModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, PaginatedResponse<EmployeePaymentModel>>> getPayments({
    int page = 1,
    EmployeePaymentFilters filters = const EmployeePaymentFilters(),
  }) {
    return _apiClient.get(
      path: ApiConfig.employeePayments,
      queryParameters: {'page': page, ...filters.toQuery()},
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        EmployeePaymentModel.fromJson,
      ),
    );
  }

  @override
  Future<Either<Failure, EmployeePaymentStats>> getPaymentStats() {
    return _apiClient.get(
      path: ApiConfig.employeePaymentStats,
      fromJson: (json) => EmployeePaymentStats.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, EmployeePaymentModel>> getPayment(int id) {
    return _apiClient.get(
      path: ApiConfig.employeePayment(id),
      fromJson: (json) => EmployeePaymentModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, EmployeePaymentModel>> createPayment(
    EmployeePaymentRequest request,
  ) {
    return _apiClient.post(
      path: ApiConfig.employeePayments,
      data: request.toJson(),
      fromJson: (json) => EmployeePaymentModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, EmployeePaymentModel>> updatePayment(
    int id,
    EmployeePaymentRequest request,
  ) {
    return _apiClient.put(
      path: ApiConfig.employeePayment(id),
      data: request.toJson(),
      fromJson: (json) => EmployeePaymentModel.fromJson(_data(json)),
    );
  }

  @override
  Future<Either<Failure, Unit>> deletePayment(int id) {
    return _apiClient.delete(
      path: ApiConfig.employeePayment(id),
      fromJson: (_) => unit,
    );
  }
}
