import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:devadhwani/config/routes/app_router.dart';
import 'package:devadhwani/config/theme/app_theme.dart';
import 'package:devadhwani/core/error/failures.dart';
import 'package:devadhwani/data/models/employee_model.dart';
import 'package:devadhwani/data/models/lookup_models.dart';
import 'package:devadhwani/data/models/paginated_response.dart';
import 'package:devadhwani/data/models/spend_shared.dart';
import 'package:devadhwani/data/models/user_model.dart';
import 'package:devadhwani/domain/repositories/employee_repository.dart';
import 'package:devadhwani/domain/repositories/lookup_repository.dart';
import 'package:devadhwani/injection_container.dart';
import 'package:devadhwani/presentation/bloc/auth/auth_bloc.dart';
import 'package:devadhwani/presentation/bloc/booking/booking_list_bloc.dart';
import 'package:devadhwani/presentation/bloc/daily_pooja/daily_pooja_bloc.dart';
import 'package:devadhwani/presentation/bloc/dashboard/dashboard_bloc.dart';
import 'package:devadhwani/presentation/bloc/lookup/lookup_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Employees extends Mock implements EmployeeRepository {}

class _Lookups extends Mock implements LookupRepository {}

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Dashboard extends MockBloc<DashboardEvent, DashboardState>
    implements DashboardBloc {}

class _Bookings extends MockBloc<BookingListEvent, BookingListState>
    implements BookingListBloc {}

class _Poojas extends MockBloc<DailyPoojaEvent, DailyPoojaState>
    implements DailyPoojaBloc {}

class _LookupBloc extends MockBloc<LookupEvent, LookupState>
    implements LookupBloc {}

PaginatedResponse<T> _page<T>(List<T> items) => PaginatedResponse(
      data: items,
      currentPage: 1,
      lastPage: 1,
      perPage: 15,
      total: items.length,
    );

const _employee = EmployeeModel(
  id: 3,
  employeeCode: 'TEMPLE/EMP/0003',
  name: 'Rajan Namboothiri Of A Rather Long Name',
  designation: 'Priest',
  contactNumber: '9876543210',
  email: 'a.very.long.email.address@example.com',
  basicSalary: 15000,
  userId: 1,
);

const _salary = EmployeeSalaryModel(
  id: 8,
  employeeName: 'Rajan',
  employeeCode: 'TEMPLE/EMP/0003',
  designation: 'Priest',
  year: 2026,
  month: 12,
  basicSalary: 15000,
  netSalary: 15000,
);

final _payment = EmployeePaymentModel(
  id: 5,
  employeeId: 3,
  employeeName: 'Rajan',
  employeeCode: 'TEMPLE/EMP/0003',
  paymentDate: DateTime(2026, 12, 20),
  paymentType: 'reimbursement',
  description: 'Travel reimbursement',
  amount: 1234567.5,
  paymentMethod: 'bank_transfer',
  accountName: 'State Bank of India Main',
  referenceNumber: 'REF-123456789',
);

const _cash =
    AccountModel(id: 1, accountType: 'cash', accountName: 'Cash');
const _bank = AccountModel(
  id: 2,
  accountType: 'bank',
  accountName: 'SBI',
  isUpiAccount: true,
  isCardAccount: true,
);

void main() {
  late _Employees repo;
  late _Auth auth;

  setUpAll(() {
    registerFallbackValue(SalaryFilters(month: DateTime(2026)));
    registerFallbackValue(const EmployeePaymentFilters());
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(
      SalaryPaymentRequest(
        paymentDate: DateTime(2026),
        paymentMethod: '',
        accountId: 0,
      ),
    );
    registerFallbackValue(
      EmployeeRequest(
        name: '',
        designation: '',
        contactNumber: '',
        dateOfJoining: DateTime(2026),
        basicSalary: 0,
      ),
    );
    registerFallbackValue(
      EmployeePaymentRequest(
        paymentDate: DateTime(2026),
        paymentType: '',
        description: '',
        amount: 0,
      ),
    );
  });

  setUp(() async {
    await sl.reset();
    repo = _Employees();
    final lookups = _Lookups();
    auth = _Auth();
    final dashboard = _Dashboard();
    final bookings = _Bookings();
    final poojas = _Poojas();
    final lookupBloc = _LookupBloc();
    when(() => dashboard.state).thenReturn(DashboardInitial());
    when(() => bookings.state).thenReturn(BookingListInitial());
    when(() => poojas.state).thenReturn(DailyPoojaInitial());
    when(() => lookupBloc.state).thenReturn(LookupInitial());
    sl
      ..registerSingleton<EmployeeRepository>(repo)
      ..registerSingleton<LookupRepository>(lookups)
      ..registerFactory<DashboardBloc>(() => dashboard)
      ..registerFactory<BookingListBloc>(() => bookings)
      ..registerFactory<DailyPoojaBloc>(() => poojas)
      ..registerFactory<LookupBloc>(() => lookupBloc);

    when(
      () => repo.getEmployees(
        page: any(named: 'page'),
        search: any(named: 'search'),
      ),
    ).thenAnswer((_) async => Right(_page([_employee])));
    when(repo.getStats).thenAnswer(
      (_) async => const Right(
        EmployeeStats(
          activeEmployees: 4,
          monthlySalary: 1234567.5,
          pendingSalaries: 2,
        ),
      ),
    );
    when(repo.getRoles).thenAnswer(
      (_) async => const Right([NamedLookup(id: 6, name: 'Staff')]),
    );
    when(repo.getActiveEmployees).thenAnswer(
      (_) async => const Right([NamedLookup(id: 3, name: 'E3 - Rajan')]),
    );
    when(() => repo.getEmployee(3))
        .thenAnswer((_) async => const Right(_employee));
    when(
      () => repo.getSalaries(
        page: any(named: 'page'),
        filters: any(named: 'filters'),
      ),
    ).thenAnswer((_) async => Right(_page([_salary])));
    when(
      () => repo.getPayments(
        page: any(named: 'page'),
        filters: any(named: 'filters'),
      ),
    ).thenAnswer((_) async => Right(_page([_payment])));
    when(repo.getPaymentStats).thenAnswer(
      (_) async => const Right(EmployeePaymentStats(total: 1234567.5)),
    );
    when(() => repo.getPayment(5)).thenAnswer((_) async => Right(_payment));
    when(lookups.getAccounts)
        .thenAnswer((_) async => const Right([_cash, _bank]));
  });

  Future<void> open(
    WidgetTester tester,
    String path, {
    List<String> permissions = const [
      'employees.read',
      'employees.create',
      'employees.update',
      'employees.delete',
    ],
  }) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => auth.state).thenReturn(
      AuthAuthenticated(
        UserModel(id: 1, name: 'U', phone: '9', permissions: permissions),
      ),
    );
    when(() => auth.currentUser).thenReturn(
      UserModel(id: 1, name: 'U', phone: '9', permissions: permissions),
    );
    final router = AppRouter(auth).router..go(path);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    // Let a focused field finish scrolling first.
    await tester.pumpAndSettle();
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  const base = '/settings/employees';

  testWidgets('employee list shows data and deactivates', (tester) async {
    when(() => repo.setEmployeeActive(3, false))
        .thenAnswer((_) async => Right(_employee.copyWith(isActive: false)));
    await open(tester, base);
    expect(find.text(_employee.name), findsOneWidget);
    expect(find.text('App User'), findsOneWidget);

    await tapOn(tester, find.byTooltip('Deactivate'));
    verify(() => repo.setEmployeeActive(3, false)).called(1);
    expect(find.text('Inactive'), findsOneWidget);
  });

  testWidgets('read-only users get no add, edit or pay buttons',
      (tester) async {
    await open(tester, base, permissions: const ['employees.read']);
    expect(find.byTooltip('Edit'), findsNothing);
    expect(find.text('Add'), findsNothing);
    await tapOn(tester, find.text('Salaries'));
    expect(find.text('Rajan'), findsOneWidget);
    expect(find.text('Pay'), findsNothing);
    expect(find.textContaining('Generate for'), findsNothing);
  });

  testWidgets('adding with a login needs a role and shows the password',
      (tester) async {
    when(() => repo.createEmployee(any()))
        .thenAnswer((_) async => const Right(_employee));
    await open(tester, '$base/new');
    Future<void> enter(String label, String text) => tester.enterText(
          find.widgetWithText(TextFormField, label),
          text,
        );
    await enter('Full Name *', 'Rajan');
    await enter('Designation *', 'Priest');
    await enter('Contact Number *', '1234567890');
    await enter('Basic Salary *', '15000');
    await tapOn(tester, find.text('Create as Application User'));
    final submit = find.widgetWithText(ElevatedButton, 'Add Employee');
    await tapOn(tester, submit);
    expect(
      find.text('Enter a valid 10-digit Indian mobile number'),
      findsOneWidget,
    );
    expect(find.text('Please select role'), findsOneWidget);
    verifyNever(() => repo.createEmployee(any()));
    // Wait for the validation snackbar over the button to go.
    await tester.pump(const Duration(seconds: 5));

    await enter('Contact Number *', '9876543210');
    await tapOn(tester, find.byType(DropdownButtonFormField<int?>));
    await tester.tap(find.text('Staff').last);
    await tester.pumpAndSettle();
    await tapOn(tester, submit);
    final request = verify(() => repo.createEmployee(captureAny()))
        .captured
        .single as EmployeeRequest;
    expect(request.appUserRoleId, 6);
    expect(find.textContaining('Password: Employee@123'), findsOneWidget);
  });

  testWidgets('edit form is filled in and saves', (tester) async {
    when(() => repo.updateEmployee(3, any()))
        .thenAnswer((_) async => const Right(_employee));
    await open(tester, base);
    await tapOn(tester, find.byTooltip('Edit'));
    expect(find.text('9876543210'), findsOneWidget);
    expect(find.text('Create as Application User'), findsNothing);
    await tapOn(tester, find.text('Update Employee'));
    verify(() => repo.updateEmployee(3, any())).called(1);
    expect(find.text('Employees'), findsOneWidget);
  });

  testWidgets('pays a salary; server errors stay in the dialog',
      (tester) async {
    var calls = 0;
    when(() => repo.paySalary(8, any())).thenAnswer(
      (_) async => calls++ == 0
          ? const Left(ValidationFailure(message: 'Insufficient balance'))
          : const Right(_salary),
    );
    await open(tester, '$base/salaries');
    await tapOn(tester, find.text('Pay'));

    // The API rejects card, so it must not be offered.
    await tapOn(tester, find.byType(DropdownButtonFormField<String>));
    expect(find.text('Card'), findsNothing);
    await tester.tap(find.text('UPI').last);
    await tester.pumpAndSettle();

    await tapOn(tester, find.text('Confirm Payment'));
    expect(find.text('Insufficient balance'), findsOneWidget);
    await tapOn(tester, find.text('Confirm Payment'));
    expect(find.text('Salary paid successfully'), findsOneWidget);
    final request = verify(() => repo.paySalary(8, captureAny()))
        .captured
        .last as SalaryPaymentRequest;
    expect(request.paymentMethod, 'upi');
    expect(request.accountId, 2);
  });

  testWidgets('generates salaries for the chosen month', (tester) async {
    when(() => repo.generateSalaries(any()))
        .thenAnswer((_) async => const Right('Generated 4 salary entries.'));
    await open(tester, '$base/salaries');
    await tapOn(tester, find.byTooltip('Previous month'));
    await tapOn(tester, find.textContaining('Generate for'));
    verifyNever(() => repo.generateSalaries(any()));
    await tapOn(tester, find.text('Generate'));
    final month = verify(() => repo.generateSalaries(captureAny()))
        .captured
        .single as DateTime;
    final now = DateTime.now();
    expect(month, DateTime(now.year, now.month - 1));
    expect(find.text('Generated 4 salary entries.'), findsOneWidget);
  });

  testWidgets('lists, filters and deletes other payments', (tester) async {
    when(() => repo.deletePayment(5)).thenAnswer((_) async => const Right(unit));
    await open(tester, '$base/payments');
    expect(find.text('Travel reimbursement'), findsOneWidget);

    await tapOn(tester, find.text('Filters'));
    await tapOn(tester, find.byType(DropdownButtonFormField<String?>));
    await tester.tap(find.text('Bonus').last);
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Apply'));
    verify(
      () => repo.getPayments(
        page: 1,
        filters: const EmployeePaymentFilters(paymentType: 'bonus'),
      ),
    ).called(1);

    await tapOn(tester, find.byTooltip('Delete'));
    expect(find.textContaining('not returned to the account'), findsOneWidget);
    await tapOn(tester, find.text('Delete'));
    verify(() => repo.deletePayment(5)).called(1);
  });

  testWidgets('records a payment from the cash account', (tester) async {
    when(() => repo.createPayment(any()))
        .thenAnswer((_) async => Right(_payment));
    await open(tester, '$base/payments');
    await tapOn(tester, find.text('Add'));
    await tapOn(tester, find.byType(DropdownButtonFormField<int?>));
    await tester.tap(find.text('E3 - Rajan').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Description *'),
      'Festival bonus',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount *'),
      '500',
    );
    await tapOn(tester, find.text('Record Payment'));
    final request = verify(() => repo.createPayment(captureAny()))
        .captured
        .single as EmployeePaymentRequest;
    expect(request.employeeId, 3);
    expect(request.accountId, 1);
    expect(request.paymentMethod, 'cash');
    expect(request.amount, 500);
  });

  testWidgets('editing a payment leaves out what the API ignores',
      (tester) async {
    when(() => repo.updatePayment(5, any()))
        .thenAnswer((_) async => Right(_payment));
    await open(tester, '$base/payments');
    await tapOn(tester, find.byTooltip('Edit'));
    expect(find.textContaining('does not adjust the account'), findsOneWidget);
    await tapOn(tester, find.text('Update Payment'));
    final request = verify(() => repo.updatePayment(5, captureAny()))
        .captured
        .single as EmployeePaymentRequest;
    expect(request.toJson().containsKey('account_id'), isFalse);
    expect(request.toJson()['payment_date'], '2026-12-20');
  });
}
