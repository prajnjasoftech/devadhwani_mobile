import 'package:devadhwani/data/models/employee_model.dart';
import 'package:devadhwani/data/models/spend_shared.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('date-only columns keep their day in every form the API sends', () {
    final day = DateTime(2026, 12, 22);
    expect(parseDateOnly('2026-12-22'), day);
    expect(parseDateOnly('2026-12-21T18:30:00.000000Z'), day); // IST server
    expect(parseDateOnly('2026-12-22T00:00:00.000000Z'), day); // UTC server
  });

  test('employee parses decimal strings and empty fields', () {
    final e = EmployeeModel.fromJson(const {
      'id': 3,
      'employee_code': 'TMP/EMP/0003',
      'name': 'Rajan',
      'designation': 'Priest',
      'contact_number': '9876543210',
      'date_of_birth': null,
      'date_of_joining': '2020-03-31T18:30:00.000000Z',
      'basic_salary': '15000.50',
      'user_id': 9,
      'is_active': true,
    });
    expect(e.basicSalary, 15000.5);
    expect(e.dateOfJoining, DateTime(2020, 4));
    expect(e.dateOfBirth, isNull);
    expect(e.isAppUser, isTrue);
  });

  test('employee request sends cleared fields as null, login only if asked',
      () {
    Map<String, dynamic> json({int? role}) => EmployeeRequest(
          name: 'A',
          designation: 'B',
          contactNumber: '9876543210',
          dateOfJoining: DateTime(2026, 1, 5),
          basicSalary: 1,
          appUserRoleId: role,
        ).toJson();
    expect(json().containsKey('email'), isTrue);
    expect(json()['date_of_joining'], '2026-01-05');
    expect(json().containsKey('create_user'), isFalse);
    expect(json(role: 4)['create_user'], isTrue);
    expect(json(role: 4)['role_id'], 4);
  });

  test('salary and payment stats parse', () {
    final s = EmployeeSalaryModel.fromJson(const {
      'id': 1,
      'employee': {'name': 'Rajan', 'employee_code': 'E1'},
      'year': 2026,
      'month': 12,
      'net_salary': '900.00',
      'payment_status': 'paid',
      'payment_method': 'cash',
    });
    expect(s.period, 'December 2026');
    expect(s.isPaid, isTrue);

    final stats = EmployeePaymentStats.fromJson(const {
      'this_month': {
        'total': '700.00',
        'by_type': [
          {'payment_type': 'bonus', 'count': 1, 'total': '700.00'},
        ],
      },
    });
    expect(stats.total, 700);
    expect(stats.byType['bonus'], 700);
  });

  test('salary month filter uses YYYY-MM', () {
    expect(
      SalaryFilters(month: DateTime(2026, 3, 9), status: 'paid').toQuery(),
      {'month': '2026-03', 'status': 'paid'},
    );
  });
}
