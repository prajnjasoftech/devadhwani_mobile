import 'package:dartz/dartz.dart';

import '../../../data/models/employee_model.dart';
import '../../../data/models/lookup_models.dart';
import '../../../domain/repositories/employee_repository.dart';
import '../../../domain/repositories/lookup_repository.dart';
import '../common/loadable_cubit.dart';
import '../common/paged_list_cubit.dart';
import '../common/spend_form_cubit.dart';

/// Dropdown keys used by the employee forms.
class EmployeeLookups {
  EmployeeLookups._();

  static const roles = 'roles';
  static const employees = 'employees';
}

typedef EmployeeStatsCubit = LoadableCubit<EmployeeStats>;
typedef EmployeePaymentStatsCubit = LoadableCubit<EmployeePaymentStats>;

/// Employee list (filtered by search text), with activate/deactivate.
class EmployeeListCubit extends PagedListCubit<EmployeeModel, String?> {
  final EmployeeRepository repository;

  EmployeeListCubit(EmployeeRepository repository)
      : repository = repository,
        super(
          (page, search) => repository.getEmployees(page: page, search: search),
          null,
        );

  Future<void> toggleActive(EmployeeModel employee) async {
    final active = !employee.isActive;
    final result = await repository.setEmployeeActive(employee.id, active);
    if (isClosed) return;
    result.fold(
      (failure) => showMessage(failure.message),
      (_) {
        replaceWhere(
          (e) => e.id == employee.id,
          employee.copyWith(isActive: active),
        );
        showMessage('Employee ${active ? 'activated' : 'deactivated'}');
      },
    );
  }
}

/// Salaries of one month, with generate and pay.
class SalaryListCubit
    extends PagedListCubit<EmployeeSalaryModel, SalaryFilters> {
  final EmployeeRepository repository;

  SalaryListCubit(EmployeeRepository repository, {DateTime? month})
      : repository = repository,
        super(
          (page, filters) =>
              repository.getSalaries(page: page, filters: filters),
          SalaryFilters(month: month ?? DateTime.now()),
        );

  Future<void> generate() async {
    final result = await repository.generateSalaries(state.filters.month);
    if (isClosed) return;
    result.fold(
      (failure) => showMessage(failure.message),
      (message) {
        showMessage(message);
        load(silent: true);
      },
    );
  }

  /// Returns an error message, or null when the salary was paid.
  Future<String?> pay(
    EmployeeSalaryModel salary,
    SalaryPaymentRequest request,
  ) async {
    final result = await repository.paySalary(salary.id, request);
    return result.fold((failure) => failure.message, (_) {
      if (!isClosed) load(silent: true);
      return null;
    });
  }
}

/// Bonus, advance and other non-salary payments.
class EmployeePaymentListCubit
    extends PagedListCubit<EmployeePaymentModel, EmployeePaymentFilters> {
  final EmployeeRepository repository;

  EmployeePaymentListCubit(EmployeeRepository repository)
      : repository = repository,
        super(
          (page, filters) =>
              repository.getPayments(page: page, filters: filters),
          const EmployeePaymentFilters(),
        );

  /// True when deleted; a failure is shown as a message.
  Future<bool> delete(EmployeePaymentModel payment) async {
    final result = await repository.deletePayment(payment.id);
    if (isClosed) return false;
    return result.fold(
      (failure) {
        showMessage(failure.message);
        return false;
      },
      (_) {
        showMessage('Payment deleted successfully');
        load(silent: true);
        return true;
      },
    );
  }
}

SpendFormCubit<EmployeeModel> employeeFormCubit(
  EmployeeRepository repository, {
  int? employeeId,
}) {
  return SpendFormCubit<EmployeeModel>(
    loader: employeeId == null ? null : () => repository.getEmployee(employeeId),
    // A login can only be created together with a new employee.
    lookupLoaders: {
      if (employeeId == null) EmployeeLookups.roles: repository.getRoles,
    },
    accountsLoader: () async => const Right(<AccountModel>[]),
  )..load();
}

SpendFormCubit<EmployeePaymentModel> employeePaymentFormCubit(
  EmployeeRepository repository,
  LookupRepository lookupRepository, {
  int? paymentId,
}) {
  // Employee, method and account can't be changed on edit, so their
  // options are only loaded for a new payment.
  final isNew = paymentId == null;
  return SpendFormCubit<EmployeePaymentModel>(
    loader: isNew ? null : () => repository.getPayment(paymentId),
    lookupLoaders: {
      if (isNew) EmployeeLookups.employees: repository.getActiveEmployees,
    },
    accountsLoader: isNew
        ? lookupRepository.getAccounts
        : () async => const Right(<AccountModel>[]),
  )..load();
}
