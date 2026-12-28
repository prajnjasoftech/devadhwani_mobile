import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../injection_container.dart';
import '../../presentation/bloc/auth/auth_bloc.dart';
import '../../presentation/bloc/booking/booking_detail_bloc.dart';
import '../../presentation/bloc/booking/booking_list_bloc.dart';
import '../../presentation/bloc/booking/create_booking_bloc.dart';
import '../../presentation/bloc/daily_pooja/daily_pooja_bloc.dart';
import '../../presentation/bloc/dashboard/dashboard_bloc.dart';
import '../../presentation/bloc/deity/deity_form_cubit.dart';
import '../../presentation/bloc/deity/deity_list_bloc.dart';
import '../../presentation/bloc/devotee/devotee_bloc.dart';
import '../../presentation/bloc/donation/donation_bloc.dart';
import '../../presentation/bloc/lookup/lookup_bloc.dart';
import '../../presentation/bloc/pooja/pooja_form_cubit.dart';
import '../../presentation/bloc/pooja/pooja_list_bloc.dart';
import '../../presentation/bloc/purchase/purchase_cubits.dart';
import '../../presentation/bloc/common/loadable_cubit.dart';
import '../../presentation/bloc/employee/employee_cubits.dart';
import '../../domain/repositories/employee_repository.dart';
import '../../presentation/bloc/expense/expense_cubits.dart';
import '../../presentation/bloc/report/report_cubit.dart';
import '../../presentation/pages/auth/login_page.dart';
import '../../presentation/pages/auth/reset_password_page.dart';
import '../../presentation/pages/auth/splash_page.dart';
import '../../presentation/pages/booking/add_payment_page.dart';
import '../../presentation/pages/booking/booking_detail_page.dart';
import '../../presentation/pages/booking/booking_list_page.dart';
import '../../presentation/pages/booking/create_booking_page.dart';
import '../../presentation/pages/daily_pooja/daily_pooja_page.dart';
import '../../presentation/pages/deity/deity_form_page.dart';
import '../../presentation/pages/deity/deity_list_page.dart';
import '../../presentation/pages/devotee/devotee_list_page.dart';
import '../../presentation/pages/donation/donation_list_page.dart';
import '../../presentation/pages/accounts/accounts_page.dart';
import '../../presentation/pages/calendar/calendar_page.dart';
import '../../presentation/pages/home/home_page.dart';
import '../../presentation/pages/pooja/pooja_form_page.dart';
import '../../presentation/pages/pooja/pooja_list_page.dart';
import '../../presentation/pages/profile/profile_page.dart';
import '../../presentation/pages/purchase/purchase_list_page.dart';
import '../../presentation/pages/purchase/purchase_form_page.dart';
import '../../presentation/pages/purchase/vendor_list_page.dart';
import '../../presentation/pages/purchase/vendor_form_page.dart';
import '../../presentation/pages/employee/employee_form_page.dart';
import '../../presentation/pages/employee/employee_list_page.dart';
import '../../presentation/pages/employee/employee_payment_form_page.dart';
import '../../presentation/pages/employee/employee_payment_list_page.dart';
import '../../presentation/pages/employee/employee_salary_list_page.dart';
import '../../presentation/pages/expense/expense_list_page.dart';
import '../../presentation/pages/expense/expense_form_page.dart';
import '../../presentation/pages/expense/expense_category_list_page.dart';
import '../../presentation/pages/expense/expense_category_form_page.dart';
import '../../presentation/pages/report/financial_report_page.dart';
import '../../presentation/pages/settings/settings_page.dart';
import '../../presentation/pages/settings/printer_settings_page.dart';
import '../../presentation/pages/shell/main_shell.dart';
import '../../presentation/pages/transactions/transactions_page.dart';

class AppRouter {
  final AuthBloc authBloc;

  AppRouter(this.authBloc);

  late final GoRouter router = GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: true,
    refreshListenable: GoRouterRefreshStream(authBloc.stream),
    redirect: _handleRedirect,
    routes: [
      // Splash
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashPage(),
      ),

      // Auth routes
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/reset-password',
        name: 'reset-password',
        builder: (context, state) => const ResetPasswordPage(),
      ),

      // Main shell
      ShellRoute(
        builder: (context, state, child) {
          return MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => sl<DashboardBloc>()),
              BlocProvider(create: (_) => sl<BookingListBloc>()),
              BlocProvider(create: (_) => sl<DailyPoojaBloc>()),
              BlocProvider(create: (_) => sl<LookupBloc>()..add(LoadLookups())),
            ],
            child: MainShell(child: child),
          );
        },
        routes: [
          // Home (Menu Grid)
          GoRoute(
            path: '/',
            name: 'home',
            builder: (context, state) => const HomePage(),
          ),

          // Transactions (grouped)
          GoRoute(
            path: '/transactions',
            name: 'transactions',
            builder: (context, state) => const TransactionsPage(),
          ),

          // Bookings
          GoRoute(
            path: '/bookings',
            name: 'bookings',
            builder: (context, state) => const BookingListPage(),
            routes: [
              GoRoute(
                path: 'create',
                name: 'create-booking',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<CreateBookingBloc>(),
                  child: const CreateBookingPage(),
                ),
              ),
              GoRoute(
                path: ':id',
                name: 'booking-detail',
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return BlocProvider(
                    create: (_) => sl<BookingDetailBloc>()
                      ..add(LoadBookingDetail(id)),
                    child: BookingDetailPage(bookingId: id),
                  );
                },
                routes: [
                  GoRoute(
                    path: 'add-payment',
                    name: 'add-payment',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      return BlocProvider(
                        create: (_) => sl<BookingDetailBloc>()
                          ..add(LoadBookingDetail(id)),
                        child: AddPaymentPage(bookingId: id),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // Daily Poojas
          GoRoute(
            path: '/daily-poojas',
            name: 'daily-poojas',
            builder: (context, state) => const DailyPoojaPage(),
          ),

          // Donations
          GoRoute(
            path: '/donations',
            name: 'donations',
            builder: (context, state) => BlocProvider(
              create: (_) => sl<DonationBloc>(),
              child: const DonationListPage(),
            ),
          ),

          // Purchases (web: /purchases, /purchases/vendors)
          GoRoute(
            path: '/purchases',
            name: 'purchases',
            builder: (context, state) => MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => PurchaseListCubit(sl())),
                BlocProvider(
                  create: (_) => purchaseOverviewCubit(sl(), sl()),
                ),
              ],
              child: const PurchaseListPage(),
            ),
            routes: [
              GoRoute(
                path: 'new',
                name: 'purchase-create',
                builder: (context, state) => BlocProvider(
                  create: (_) => purchaseFormCubit(sl(), sl()),
                  child: const PurchaseFormPage(),
                ),
              ),
              GoRoute(
                path: 'vendors',
                name: 'vendors',
                builder: (context, state) => BlocProvider(
                  create: (_) => VendorListCubit(sl()),
                  child: const VendorListPage(),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'vendor-create',
                    builder: (context, state) => BlocProvider(
                      create: (_) => vendorFormCubit(sl()),
                      child: const VendorFormPage(),
                    ),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    name: 'vendor-edit',
                    builder: (context, state) => BlocProvider(
                      create: (_) => vendorFormCubit(
                        sl(),
                        vendorId: int.parse(state.pathParameters['id']!),
                      ),
                      child: const VendorFormPage(),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: ':id/edit',
                name: 'purchase-edit',
                builder: (context, state) => BlocProvider(
                  create: (_) => purchaseFormCubit(
                    sl(),
                    sl(),
                    purchaseId: int.parse(state.pathParameters['id']!),
                  ),
                  child: const PurchaseFormPage(),
                ),
              ),
            ],
          ),

          // Expenses (web: /expenses, /expenses/categories)
          GoRoute(
            path: '/expenses',
            name: 'expenses',
            builder: (context, state) => MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => ExpenseListCubit(sl())),
                BlocProvider(
                  create: (_) => expenseOverviewCubit(sl(), sl()),
                ),
              ],
              child: const ExpenseListPage(),
            ),
            routes: [
              GoRoute(
                path: 'new',
                name: 'expense-create',
                builder: (context, state) => BlocProvider(
                  create: (_) => expenseFormCubit(sl(), sl()),
                  child: const ExpenseFormPage(),
                ),
              ),
              GoRoute(
                path: 'categories',
                name: 'expense-categories',
                builder: (context, state) => BlocProvider(
                  create: (_) => ExpenseCategoryListCubit(sl()),
                  child: const ExpenseCategoryListPage(),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'expense-category-create',
                    builder: (context, state) => BlocProvider(
                      create: (_) => expenseCategoryFormCubit(sl()),
                      child: const ExpenseCategoryFormPage(),
                    ),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    name: 'expense-category-edit',
                    builder: (context, state) => BlocProvider(
                      create: (_) => expenseCategoryFormCubit(
                        sl(),
                        categoryId: int.parse(state.pathParameters['id']!),
                      ),
                      child: const ExpenseCategoryFormPage(),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: ':id/edit',
                name: 'expense-edit',
                builder: (context, state) => BlocProvider(
                  create: (_) => expenseFormCubit(
                    sl(),
                    sl(),
                    expenseId: int.parse(state.pathParameters['id']!),
                  ),
                  child: const ExpenseFormPage(),
                ),
              ),
            ],
          ),

          // Reports
          GoRoute(
            path: '/reports',
            name: 'reports',
            builder: (context, state) => BlocProvider(
              create: (_) => sl<ReportCubit>(),
              child: const FinancialReportPage(),
            ),
          ),

          // Accounts
          GoRoute(
            path: '/accounts',
            name: 'accounts',
            builder: (context, state) => const AccountsPage(),
            routes: [
              GoRoute(
                path: 'list',
                name: 'accounts-list',
                builder: (context, state) => const _PlaceholderPage(title: 'Accounts List'),
              ),
              GoRoute(
                path: 'ledger',
                name: 'accounts-ledger',
                builder: (context, state) => const _PlaceholderPage(title: 'Ledger'),
              ),
            ],
          ),

          // Calendar
          GoRoute(
            path: '/calendar',
            name: 'calendar',
            builder: (context, state) => const CalendarPage(),
          ),

          // Devotees
          GoRoute(
            path: '/devotees',
            name: 'devotees',
            builder: (context, state) => BlocProvider(
              create: (_) => sl<DevoteeBloc>(),
              child: const DevoteeListPage(),
            ),
          ),

          // Profile
          GoRoute(
            path: '/profile',
            name: 'profile',
            builder: (context, state) => const ProfilePage(),
          ),

          // Settings
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsPage(),
            routes: [
              GoRoute(
                path: 'printer',
                name: 'printer-settings',
                builder: (context, state) => const PrinterSettingsPage(),
              ),
              GoRoute(
                path: 'deities',
                name: 'deities-settings',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<DeityListBloc>(),
                  child: const DeityListPage(),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'deity-create',
                    builder: (context, state) => BlocProvider(
                      create: (_) => DeityFormCubit(repository: sl()),
                      child: const DeityFormPage(),
                    ),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    name: 'deity-edit',
                    builder: (context, state) => BlocProvider(
                      create: (_) => DeityFormCubit(
                        repository: sl(),
                        deityId: int.parse(state.pathParameters['id']!),
                      )..load(),
                      child: const DeityFormPage(),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'poojas',
                name: 'poojas-settings',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<PoojaListBloc>(),
                  child: const PoojaListPage(),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'pooja-create',
                    builder: (context, state) => BlocProvider(
                      create: (_) => PoojaFormCubit(repository: sl()),
                      child: const PoojaFormPage(),
                    ),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    name: 'pooja-edit',
                    builder: (context, state) => BlocProvider(
                      create: (_) => PoojaFormCubit(
                        repository: sl(),
                        poojaId: int.parse(state.pathParameters['id']!),
                      )..load(),
                      child: const PoojaFormPage(),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'employees',
                name: 'employees-settings',
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider(create: (_) => EmployeeListCubit(sl())),
                    BlocProvider(
                      create: (_) => LoadableCubit(
                        sl<EmployeeRepository>().getStats,
                      ),
                    ),
                  ],
                  child: const EmployeeListPage(),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'employee-create',
                    builder: (context, state) => BlocProvider(
                      create: (_) => employeeFormCubit(sl()),
                      child: const EmployeeFormPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'salaries',
                    name: 'employee-salaries',
                    builder: (context, state) => BlocProvider(
                      create: (_) => SalaryListCubit(sl()),
                      child: const EmployeeSalaryListPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'payments',
                    name: 'employee-payments',
                    builder: (context, state) => MultiBlocProvider(
                      providers: [
                        BlocProvider(
                          create: (_) => EmployeePaymentListCubit(sl()),
                        ),
                        BlocProvider(
                          create: (_) => LoadableCubit(
                            sl<EmployeeRepository>().getPaymentStats,
                          ),
                        ),
                        BlocProvider(
                          create: (_) => LoadableCubit(
                            sl<EmployeeRepository>().getActiveEmployees,
                          ),
                        ),
                      ],
                      child: const EmployeePaymentListPage(),
                    ),
                    routes: [
                      GoRoute(
                        path: 'new',
                        name: 'employee-payment-create',
                        builder: (context, state) => BlocProvider(
                          create: (_) => employeePaymentFormCubit(sl(), sl()),
                          child: const EmployeePaymentFormPage(),
                        ),
                      ),
                      GoRoute(
                        path: ':id/edit',
                        name: 'employee-payment-edit',
                        builder: (context, state) => BlocProvider(
                          create: (_) => employeePaymentFormCubit(
                            sl(),
                            sl(),
                            paymentId: int.parse(state.pathParameters['id']!),
                          ),
                          child: const EmployeePaymentFormPage(),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: ':id/edit',
                    name: 'employee-edit',
                    builder: (context, state) => BlocProvider(
                      create: (_) => employeeFormCubit(
                        sl(),
                        employeeId: int.parse(state.pathParameters['id']!),
                      ),
                      child: const EmployeeFormPage(),
                    ),
                  ),
                ],
              ),
              // Placeholder routes for settings pages (to be implemented)
              GoRoute(
                path: 'users',
                name: 'users-settings',
                builder: (context, state) => const _PlaceholderPage(title: 'Users'),
              ),
              GoRoute(
                path: 'roles',
                name: 'roles-settings',
                builder: (context, state) => const _PlaceholderPage(title: 'Roles'),
              ),
              GoRoute(
                path: 'temple',
                name: 'temple-settings',
                builder: (context, state) => const _PlaceholderPage(title: 'Temple Settings'),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  String? _handleRedirect(BuildContext context, GoRouterState state) {
    final authState = authBloc.state;
    final isOnSplash = state.matchedLocation == '/splash';
    final isOnLogin = state.matchedLocation == '/login';
    final isOnResetPassword = state.matchedLocation == '/reset-password';

    // While checking auth, stay on splash
    if (authState is AuthInitial || authState is AuthLoading) {
      return isOnSplash ? null : '/splash';
    }

    // If authenticated
    if (authState is AuthAuthenticated) {
      // If on auth pages, redirect to home
      if (isOnSplash || isOnLogin || isOnResetPassword) {
        return '/';
      }
      return null;
    }

    // If must reset password
    if (authState is AuthMustResetPassword) {
      return isOnResetPassword ? null : '/reset-password';
    }

    // If unauthenticated
    if (authState is AuthUnauthenticated || authState is AuthError) {
      // Allow staying on login page
      if (isOnLogin) {
        return null;
      }
      return '/login';
    }

    return null;
  }
}

// Placeholder page for settings that aren't implemented yet
class _PlaceholderPage extends StatelessWidget {
  final String title;

  const _PlaceholderPage({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.construction, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              '$title\nComing Soon',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}

// Helper class to listen to BLoC stream for GoRouter refresh
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final dynamic _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
