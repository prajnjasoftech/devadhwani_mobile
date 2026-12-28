import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import 'spend_shared.dart';

DateTime? _dateOrNull(dynamic value) =>
    toNullableString(value) == null ? null : parseDateOnly(value);

Map<String, dynamic> _mapOf(dynamic value) =>
    value is Map<String, dynamic> ? value : const {};

/// A temple employee (`/employees`).
class EmployeeModel extends Equatable {
  final int id;
  final String employeeCode;
  final String name;
  final String designation;
  final String contactNumber;
  final String? alternateContact;
  final String? email;
  final String? address;
  final DateTime? dateOfBirth;
  final DateTime? dateOfJoining;
  final double basicSalary;
  final String? bankName;
  final String? bankAccountNumber;
  final String? ifscCode;
  final String? panNumber;
  final String? aadhaarNumber;
  final String? notes;

  /// Set when the employee can also log in to the app.
  final int? userId;
  final bool isActive;

  const EmployeeModel({
    required this.id,
    required this.employeeCode,
    required this.name,
    required this.designation,
    required this.contactNumber,
    this.alternateContact,
    this.email,
    this.address,
    this.dateOfBirth,
    this.dateOfJoining,
    this.basicSalary = 0,
    this.bankName,
    this.bankAccountNumber,
    this.ifscCode,
    this.panNumber,
    this.aadhaarNumber,
    this.notes,
    this.userId,
    this.isActive = true,
  });

  bool get isAppUser => userId != null;

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    return EmployeeModel(
      id: toIntValue(json['id']),
      employeeCode: json['employee_code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      designation: json['designation']?.toString() ?? '',
      contactNumber: json['contact_number']?.toString() ?? '',
      alternateContact: toNullableString(json['alternate_contact']),
      email: toNullableString(json['email']),
      address: toNullableString(json['address']),
      dateOfBirth: _dateOrNull(json['date_of_birth']),
      dateOfJoining: _dateOrNull(json['date_of_joining']),
      basicSalary: toDoubleValue(json['basic_salary']),
      bankName: toNullableString(json['bank_name']),
      bankAccountNumber: toNullableString(json['bank_account_number']),
      ifscCode: toNullableString(json['ifsc_code']),
      panNumber: toNullableString(json['pan_number']),
      aadhaarNumber: toNullableString(json['aadhaar_number']),
      notes: toNullableString(json['notes']),
      userId: toNullableInt(json['user_id']),
      isActive: toBoolValue(json['is_active'], fallback: true),
    );
  }

  EmployeeModel copyWith({bool? isActive}) => EmployeeModel(
        id: id,
        employeeCode: employeeCode,
        name: name,
        designation: designation,
        contactNumber: contactNumber,
        alternateContact: alternateContact,
        email: email,
        address: address,
        dateOfBirth: dateOfBirth,
        dateOfJoining: dateOfJoining,
        basicSalary: basicSalary,
        bankName: bankName,
        bankAccountNumber: bankAccountNumber,
        ifscCode: ifscCode,
        panNumber: panNumber,
        aadhaarNumber: aadhaarNumber,
        notes: notes,
        userId: userId,
        isActive: isActive ?? this.isActive,
      );

  @override
  List<Object?> get props => [
        id,
        employeeCode,
        name,
        designation,
        contactNumber,
        alternateContact,
        email,
        address,
        dateOfBirth,
        dateOfJoining,
        basicSalary,
        bankName,
        bankAccountNumber,
        ifscCode,
        panNumber,
        aadhaarNumber,
        notes,
        userId,
        isActive,
      ];
}

/// Body of `POST /employees` and `PUT /employees/{id}`.
class EmployeeRequest {
  final String name;
  final String designation;
  final String contactNumber;
  final String? alternateContact;
  final String? email;
  final String? address;
  final DateTime? dateOfBirth;
  final DateTime dateOfJoining;
  final double basicSalary;
  final String? bankName;
  final String? bankAccountNumber;
  final String? ifscCode;
  final String? panNumber;
  final String? aadhaarNumber;
  final String? notes;

  /// Role of the login to create with the employee; null creates none.
  /// Only used when adding.
  final int? appUserRoleId;

  const EmployeeRequest({
    required this.name,
    required this.designation,
    required this.contactNumber,
    this.alternateContact,
    this.email,
    this.address,
    this.dateOfBirth,
    required this.dateOfJoining,
    required this.basicSalary,
    this.bankName,
    this.bankAccountNumber,
    this.ifscCode,
    this.panNumber,
    this.aadhaarNumber,
    this.notes,
    this.appUserRoleId,
  });

  /// Empty fields are sent as null, so clearing one on edit is saved.
  Map<String, dynamic> toJson() => {
        'name': name,
        'designation': designation,
        'contact_number': contactNumber,
        'alternate_contact': alternateContact,
        'email': email,
        'address': address,
        'date_of_birth':
            dateOfBirth == null ? null : apiDateString(dateOfBirth!),
        'date_of_joining': apiDateString(dateOfJoining),
        'basic_salary': basicSalary,
        'bank_name': bankName,
        'bank_account_number': bankAccountNumber,
        'ifsc_code': ifscCode,
        'pan_number': panNumber,
        'aadhaar_number': aadhaarNumber,
        'notes': notes,
        if (appUserRoleId != null) ...{
          'create_user': true,
          'role_id': appUserRoleId,
        },
      };
}

/// The cards above the employee list (`/employees/stats`).
class EmployeeStats extends Equatable {
  final int activeEmployees;
  final double monthlySalary;
  final int pendingSalaries;

  const EmployeeStats({
    this.activeEmployees = 0,
    this.monthlySalary = 0,
    this.pendingSalaries = 0,
  });

  factory EmployeeStats.fromJson(Map<String, dynamic> json) => EmployeeStats(
        activeEmployees: toIntValue(json['total_employees']),
        monthlySalary: toDoubleValue(json['total_monthly_salary']),
        pendingSalaries: toIntValue(json['pending_salaries']),
      );

  @override
  List<Object?> get props => [activeEmployees, monthlySalary, pendingSalaries];
}

/// One employee's salary for one month (`/employee-salaries`).
class EmployeeSalaryModel extends Equatable {
  final int id;
  final String employeeName;
  final String employeeCode;
  final String designation;
  final int year;
  final int month;
  final double basicSalary;
  final double allowances;
  final double deductions;
  final double netSalary;
  final String paymentStatus;
  final DateTime? paymentDate;
  final String? paymentMethod;
  final String? accountName;

  const EmployeeSalaryModel({
    required this.id,
    required this.employeeName,
    this.employeeCode = '',
    this.designation = '',
    required this.year,
    required this.month,
    this.basicSalary = 0,
    this.allowances = 0,
    this.deductions = 0,
    this.netSalary = 0,
    this.paymentStatus = 'pending',
    this.paymentDate,
    this.paymentMethod,
    this.accountName,
  });

  bool get isPaid => paymentStatus == 'paid';
  bool get isPending => paymentStatus == 'pending';

  /// "December 2026"
  String get period => DateFormat('MMMM yyyy').format(DateTime(year, month));

  factory EmployeeSalaryModel.fromJson(Map<String, dynamic> json) {
    final employee = _mapOf(json['employee']);
    return EmployeeSalaryModel(
      id: toIntValue(json['id']),
      employeeName: employee['name']?.toString() ?? '-',
      employeeCode: employee['employee_code']?.toString() ?? '',
      designation: employee['designation']?.toString() ?? '',
      year: toIntValue(json['year']),
      month: toIntValue(json['month']),
      basicSalary: toDoubleValue(json['basic_salary']),
      allowances: toDoubleValue(json['allowances']),
      deductions: toDoubleValue(json['deductions']),
      netSalary: toDoubleValue(json['net_salary']),
      paymentStatus:
          toNullableString(json['payment_status'] ?? json['status']) ??
              'pending',
      paymentDate: _dateOrNull(json['payment_date']),
      paymentMethod: toNullableString(json['payment_method']),
      accountName: toNullableString(_mapOf(json['account'])['account_name']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        employeeName,
        employeeCode,
        designation,
        year,
        month,
        basicSalary,
        allowances,
        deductions,
        netSalary,
        paymentStatus,
        paymentDate,
        paymentMethod,
        accountName,
      ];
}

/// Month as the salary endpoints expect it: "2026-12".
String apiMonthString(DateTime month) => DateFormat('yyyy-MM').format(month);

class SalaryFilters extends Equatable {
  final DateTime month;

  /// 'pending', 'paid' or null for all.
  final String? status;

  const SalaryFilters({required this.month, this.status});

  Map<String, dynamic> toQuery() => {
        'month': apiMonthString(month),
        if (status != null) 'status': status,
      };

  @override
  List<Object?> get props => [month, status];
}

/// Body of `POST /employee-salaries/{id}/pay`. The API always pays the
/// full net salary.
class SalaryPaymentRequest {
  final DateTime paymentDate;
  final String paymentMethod;
  final int accountId;
  final String? referenceNumber;

  const SalaryPaymentRequest({
    required this.paymentDate,
    required this.paymentMethod,
    required this.accountId,
    this.referenceNumber,
  });

  Map<String, dynamic> toJson() => {
        'payment_date': apiDateString(paymentDate),
        'payment_method': paymentMethod,
        'account_id': accountId,
        'reference_number': referenceNumber,
      };
}

/// Kinds of non-salary payment, with the labels the web uses.
const employeePaymentTypes = <String, String>{
  'bonus': 'Bonus',
  'advance': 'Advance',
  'reimbursement': 'Reimbursement',
  'incentive': 'Incentive',
  'other': 'Other',
};

/// A bonus, advance or other non-salary payment (`/employee-payments`).
class EmployeePaymentModel extends Equatable {
  final int id;
  final String paymentNumber;
  final int employeeId;
  final String employeeName;
  final String employeeCode;
  final DateTime paymentDate;
  final String paymentType;
  final String description;
  final double amount;
  final String? paymentMethod;
  final String? accountName;
  final String? referenceNumber;
  final String? notes;

  const EmployeePaymentModel({
    required this.id,
    this.paymentNumber = '',
    required this.employeeId,
    this.employeeName = '-',
    this.employeeCode = '',
    required this.paymentDate,
    required this.paymentType,
    required this.description,
    required this.amount,
    this.paymentMethod,
    this.accountName,
    this.referenceNumber,
    this.notes,
  });

  String get typeLabel => employeePaymentTypes[paymentType] ?? 'Other';

  factory EmployeePaymentModel.fromJson(Map<String, dynamic> json) {
    final employee = _mapOf(json['employee']);
    return EmployeePaymentModel(
      id: toIntValue(json['id']),
      paymentNumber: json['payment_number']?.toString() ?? '',
      employeeId: toIntValue(json['employee_id']),
      employeeName: employee['name']?.toString() ?? '-',
      employeeCode: employee['employee_code']?.toString() ?? '',
      paymentDate: parseDateOnly(json['payment_date']),
      paymentType: json['payment_type']?.toString() ?? 'other',
      description: json['description']?.toString() ?? '',
      amount: toDoubleValue(json['amount']),
      paymentMethod: toNullableString(json['payment_method']),
      accountName: toNullableString(_mapOf(json['account'])['account_name']),
      referenceNumber: toNullableString(json['reference_number']),
      notes: toNullableString(json['notes']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        paymentNumber,
        employeeId,
        employeeName,
        employeeCode,
        paymentDate,
        paymentType,
        description,
        amount,
        paymentMethod,
        accountName,
        referenceNumber,
        notes,
      ];
}

class EmployeePaymentFilters extends Equatable {
  final int? employeeId;
  final String? paymentType;
  final DateTime? dateFrom;
  final DateTime? dateTo;

  const EmployeePaymentFilters({
    this.employeeId,
    this.paymentType,
    this.dateFrom,
    this.dateTo,
  });

  int get activeCount => [employeeId, paymentType, dateFrom, dateTo]
      .where((v) => v != null)
      .length;

  Map<String, dynamic> toQuery() => {
        if (employeeId != null) 'employee_id': employeeId,
        if (paymentType != null) 'payment_type': paymentType,
        if (dateFrom != null) 'date_from': apiDateString(dateFrom!),
        if (dateTo != null) 'date_to': apiDateString(dateTo!),
      };

  @override
  List<Object?> get props => [employeeId, paymentType, dateFrom, dateTo];
}

/// Body of `POST /employee-payments` and `PUT /employee-payments/{id}`.
/// Leave [employeeId], [paymentMethod] and [accountId] out when editing:
/// the API does not change them.
class EmployeePaymentRequest {
  final int? employeeId;
  final DateTime paymentDate;
  final String paymentType;
  final String description;
  final double amount;
  final String? paymentMethod;
  final int? accountId;
  final String? referenceNumber;
  final String? notes;

  const EmployeePaymentRequest({
    this.employeeId,
    required this.paymentDate,
    required this.paymentType,
    required this.description,
    required this.amount,
    this.paymentMethod,
    this.accountId,
    this.referenceNumber,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        if (employeeId != null) 'employee_id': employeeId,
        'payment_date': apiDateString(paymentDate),
        'payment_type': paymentType,
        'description': description,
        'amount': amount,
        if (paymentMethod != null) 'payment_method': paymentMethod,
        if (accountId != null) 'account_id': accountId,
        'reference_number': referenceNumber,
        'notes': notes,
      };
}

/// This month's non-salary payments (`/employee-payments/stats`).
class EmployeePaymentStats extends Equatable {
  final double total;
  final Map<String, double> byType;

  const EmployeePaymentStats({this.total = 0, this.byType = const {}});

  factory EmployeePaymentStats.fromJson(Map<String, dynamic> json) {
    final month = _mapOf(json['this_month']);
    return EmployeePaymentStats(
      total: toDoubleValue(month['total']),
      byType: {
        for (final row in month['by_type'] as List<dynamic>? ?? const [])
          _mapOf(row)['payment_type'].toString():
              toDoubleValue(_mapOf(row)['total']),
      },
    );
  }

  @override
  List<Object?> get props => [total, byType];
}
