import 'dart:async';
import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:devadhwani/config/theme/app_theme.dart';
import 'package:devadhwani/core/error/failures.dart';
import 'package:devadhwani/core/printing/printing.dart';
import 'package:devadhwani/data/models/report_model.dart';
import 'package:devadhwani/domain/repositories/report_repository.dart';
import 'package:devadhwani/presentation/bloc/auth/auth_bloc.dart';
import 'package:devadhwani/presentation/bloc/report/report_cubit.dart';
import 'package:devadhwani/presentation/pages/report/financial_report_page.dart';
import 'package:devadhwani/presentation/widgets/report/report_pdf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Repo extends Mock implements ReportRepository {}

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

Map<String, dynamic> _due(int id, String kind) => {
      'id': id,
      '${kind}_number': 'TEMPLE/${kind.toUpperCase()}/202612/000$id',
      '${kind}_date': '20 Dec 2026',
      'vendor_name': 'RMR Florist',
      'category': 'Flowers',
      'total_amount': 500,
      'paid_amount': 100.5,
      'balance_amount': 399.5,
      'payment_status': 'partial',
    };

/// Shaped like ReportController::daily.
Map<String, dynamic> _json({int dueBookings = 12}) => {
      'income': {
        'bookings': {
          'data': [
            {
              'pooja_name': 'ഗണപതി ഹോമം Ganapathi Homam With A Long Name',
              'quantity': 4,
              'total_amount': 1234567.5,
              'paid_amount': 1000000,
              'pending_amount': 234567.5,
              'bookings_count': 1,
            },
          ],
          'count': 1,
          'total_amount': 1234567.5,
          'total_paid': 1000000,
          'total_pending': 234567.5,
        },
        'donations': {
          'financial': {
            'data': [
              {'head_name': 'General', 'count': 2, 'total_amount': 700},
            ],
            'count': 2,
            'total_amount': 700,
          },
          'asset': {'data': <dynamic>[], 'count': 0, 'total_value': 0},
          'total_amount': 700,
        },
      },
      'expenses': {
        'purchases': {
          'data': [
            {
              'category_name': 'Flowers',
              'count': 1,
              'total_amount': 500,
              'paid_amount': 100.5,
              'pending_amount': 399.5,
            },
          ],
          'count': 1,
          'total_amount': 500,
          'total_paid': 100.5,
          'total_pending': 399.5,
        },
        'expenses': {'data': <dynamic>[], 'count': 0},
        'salaries': {
          'data': [
            {
              'employee_name': 'Rajan',
              'employee_code': 'E1',
              'count': 1,
              'total_net_salary': 15000,
            },
          ],
          'count': 1,
          'total_paid': 15000,
        },
        'employee_payments': {
          'data': [
            {
              'employee_name': 'Rajan',
              'payment_type': 'bonus',
              'payment_date': '20 Dec 2026',
              'amount': 50,
              'description': null,
            },
          ],
          'count': 1,
          'total_paid': 50,
        },
      },
      'summary': {
        'total_income': 1000700,
        'total_expenses': 15150.5,
        'net_balance': 985549.5,
      },
      'pending': {
        'receivables': {
          'bookings': {
            'data': [for (var i = 0; i < dueBookings; i++) _due(i, 'booking')],
            'count': dueBookings,
            'total': 399.5 * dueBookings,
          },
          'total': 399.5 * dueBookings,
        },
        'payables': {
          'purchases': {
            'data': [_due(1, 'purchase')],
            'count': 1,
            'total': 399.5,
          },
          'expenses': {'data': <dynamic>[], 'count': 0, 'total': 0},
          'salaries': {
            'data': [
              {
                'employee_name': 'Suma',
                'employee_code': 'E2',
                'month_year': '12/2026',
                'net_salary': 900,
                'paid_amount': 0,
                'balance_amount': 900,
                'payment_status': 'pending',
              },
            ],
            'count': 1,
            'total': 900,
          },
          'total': 1299.5,
        },
      },
    };

void main() {
  setUpAll(
    () => registerFallbackValue(ReportRange(DateTime(2026), DateTime(2026))),
  );

  test('periods follow the web rules', () {
    // A Monday.
    Map<String, dynamic> q(ReportPeriod p, [DateTime? now]) =>
        ReportRange.of(p, now: now ?? DateTime(2026, 12, 28, 23, 50)).toQuery();
    expect(q(ReportPeriod.yesterday)['start_date'], '2026-12-27');
    expect(
      q(ReportPeriod.thisWeek),
      {'start_date': '2026-12-27', 'end_date': '2026-12-28'},
    );
    expect(
      q(ReportPeriod.thisWeek, DateTime(2026, 12, 27))['start_date'],
      '2026-12-27',
    );
    expect(
      q(ReportPeriod.thisMonth),
      {'start_date': '2026-12-01', 'end_date': '2026-12-31'},
    );
    expect(
      q(ReportPeriod.lastMonth, DateTime(2027, 1, 31)),
      {'start_date': '2026-12-01', 'end_date': '2026-12-31'},
    );
    expect(
      q(ReportPeriod.thisYear),
      {'start_date': '2026-01-01', 'end_date': '2026-12-28'},
    );
  });

  test('parses sections, leaves out empty ones, adds up pending rows', () {
    final r = FinancialReport.fromJson(_json());
    expect(r.netBalance, 985549.5);
    expect(r.income.map((s) => s.title), [
      'Bookings (Pooja-wise)',
      'Financial Donations (Head-wise)',
    ]);
    expect(r.expenses.length, 3);
    expect(r.expenses.first.headline, 100.5);
    expect(r.expenses.last.lines.single.details, 'Bonus  •  20 Dec 2026');
    expect(r.payablesCount, 2);
    expect(r.pendingReceivables.single.total, 6000);
    expect(r.pendingReceivables.single.paid, 1206);
    expect(r.expensesByKind.keys, ['Purchases', 'Salaries', 'Employee Payments']);
    expect(FinancialReport.fromJson(const {}).isEmpty, isTrue);
  });

  test('a slow older report never replaces a newer one', () async {
    final repo = _Repo();
    final slow = Completer<Either<Failure, FinancialReport>>();
    final cubit = ReportCubit(repository: repo);
    when(() => repo.getReport(cubit.state.range))
        .thenAnswer((_) => slow.future);
    final month = ReportRange.of(ReportPeriod.lastMonth);
    when(() => repo.getReport(month)).thenAnswer(
      (_) async => const Right(FinancialReport(totalIncome: 2)),
    );
    final first = cubit.load();
    await cubit.selectPeriod(ReportPeriod.lastMonth);
    slow.complete(const Right(FinancialReport(totalIncome: 1)));
    await first;
    expect(cubit.state.range, month);
    expect(cubit.state.report!.totalIncome, 2);
  });

  test('PDF pages keep every row, stay in bounds and never end in a heading',
      () {
    final blocks = reportBlocks(
      FinancialReport.fromJson(_json(dueBookings: 300)),
      range: ReportRange.of(ReportPeriod.thisYear),
      templeName: 'Temple',
    );
    final pages = paginateReport(blocks);
    expect(pages.expand((p) => p).toList(), blocks);
    expect(pages.length, greaterThan(7));
    for (final page in pages) {
      expect(page.last.keepWithNext, isFalse);
      expect(page.fold<double>(0, (s, b) => s + b.height), lessThan(751));
    }
  });

  test('thermal receipt has the totals', () {
    final text = utf8.decode(
      FinancialReportReceipt(
        report: FinancialReport.fromJson(_json()),
        range: ReportRange.of(ReportPeriod.today),
        templeName: 'Temple',
      ).generate(),
      allowMalformed: true,
    );
    expect(text, contains('Rs.9,85,549.50'));
    expect(text, contains('Salaries Paid'));
  });

  group('screen', () {
    late _Repo repo;

    Future<void> open(
      WidgetTester tester, {
      Size size = const Size(360, 740),
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = _Auth();
      when(() => auth.state).thenReturn(AuthInitial());
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider(create: (_) => ReportCubit(repository: repo)),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const FinancialReportPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    setUp(() {
      repo = _Repo();
      when(() => repo.getReport(any()))
          .thenAnswer((_) async => Right(FinancialReport.fromJson(_json())));
    });

    for (final size in const [Size(360, 740), Size(1200, 900)]) {
      testWidgets('shows every section at ${size.width}', (tester) async {
        await open(tester, size: size);
        expect(find.text('₹9,85,549.50'), findsWidgets);
        expect(find.text('Paid vs Pending', skipOffstage: false), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Show all 12'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Show all 12'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Show all 12'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Pending Salary Payments'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Show all 12'), findsNothing);
      });
    }

    testWidgets('changes period and opens the PDF', (tester) async {
      await open(tester);
      await tester.tap(find.text('Yesterday'));
      await tester.pumpAndSettle();
      verify(() => repo.getReport(ReportRange.of(ReportPeriod.yesterday)))
          .called(1);
      await tester.tap(find.byTooltip('PDF'));
      await tester.pumpAndSettle();
      expect(find.text('Print / Save PDF'), findsOneWidget);
      expect(find.textContaining('Page 1 of'), findsOneWidget);
    });

    testWidgets('shows an error with retry', (tester) async {
      when(() => repo.getReport(any())).thenAnswer(
        (_) async => const Left(ServerFailure(message: 'Server down')),
      );
      await open(tester);
      expect(find.text('Server down'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
