class ApiConfig {
  // Use localhost for web testing, remote for mobile
  static const String baseUrl = 'http://16.112.73.121/api';
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Auth endpoints
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String resetPassword = '/auth/reset-password';

  // Dashboard endpoints
  static const String dashboardStats = '/dashboard/mobile';
  static const String dashboardSummary = '/dashboard/summary';
  static const String dashboardCharts = '/dashboard/charts';
  static const String dashboardToday = '/dashboard/today';
  static const String dashboardRecentBookings = '/dashboard/recent-bookings';

  // Temple endpoints
  static const String myTemple = '/my-temple';

  // Booking endpoints
  static const String bookings = '/bookings';
  static const String bookingStats = '/bookings/stats';
  static String booking(int id) => '/bookings/$id';
  static String bookingPayments(int id) => '/bookings/$id/payments';

  // Daily Pooja endpoints
  static const String dailyPoojas = '/daily-poojas';
  static String completePooja(int id) => '/daily-poojas/$id/complete';
  static const String batchComplete = '/daily-poojas/batch-complete';

  // Lookup endpoints
  static const String deities = '/deities/all';
  static const String poojas = '/poojas/all';
  static const String nakshathras = '/nakshathras';
  static const String accountsAll = '/accounts/all';

  // Deity management endpoints (Settings > Deities)
  static const String deityList = '/deities';
  static String deity(int id) => '/deities/$id';

  // Pooja management endpoints (Settings > Poojas)
  static const String poojaList = '/poojas';
  static String pooja(int id) => '/poojas/$id';

  // Devotee endpoints
  static const String devotees = '/devotees';
  static String devotee(int id) => '/devotees/$id';

  // Donation endpoints
  static const String donations = '/donations';
  static String donation(int id) => '/donations/$id';
  static const String donationHeads = '/donation-heads';
  static const String assetTypes = '/asset-types';

  // Purchase endpoints (web: Purchases, Manage Vendors)
  static const String purchases = '/purchases';
  static const String purchaseStats = '/purchases/stats';
  static String purchase(int id) => '/purchases/$id';
  static String purchasePayment(int id) => '/purchases/$id/payment';
  static const String vendors = '/vendors';
  static const String vendorsAll = '/vendors/all';
  static String vendor(int id) => '/vendors/$id';
  static const String purchaseCategories = '/purchase-categories';
  static const String purchaseCategoriesAll = '/purchase-categories/all';
  static const String purchasePurposes = '/purchase-purposes';
  static const String purchasePurposesAll = '/purchase-purposes/all';

  // Expense endpoints (web: Expenses, Manage Categories)
  static const String expenses = '/expenses';
  static const String expenseStats = '/expenses/stats';
  static String expense(int id) => '/expenses/$id';
  static String expensePayment(int id) => '/expenses/$id/payment';
  static const String expenseCategories = '/expense-categories';
  static const String expenseCategoriesAll = '/expense-categories/all';
  static String expenseCategory(int id) => '/expense-categories/$id';

  // Employee endpoints (Settings > Employees)
  static const String employees = '/employees';
  static const String employeesAll = '/employees/all';
  static const String employeeStats = '/employees/stats';
  static String employee(int id) => '/employees/$id';
  static const String employeeSalaries = '/employee-salaries';
  static const String employeeSalariesGenerate = '/employee-salaries/generate';
  static String employeeSalaryPay(int id) => '/employee-salaries/$id/pay';
  static const String employeePayments = '/employee-payments';
  static const String employeePaymentStats = '/employee-payments/stats';
  static String employeePayment(int id) => '/employee-payments/$id';
  static const String rolesAll = '/roles/all';

  // Report endpoints
  static const String dailyReport = '/reports/daily';
}
