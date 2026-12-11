import 'package:flutter_test/flutter_test.dart';
import 'package:devadhwani/data/models/booking_model.dart';
import 'package:devadhwani/domain/repositories/booking_repository.dart';
import 'package:devadhwani/domain/repositories/devotee_repository.dart';
import 'package:devadhwani/data/models/booking_stats_model.dart';
import 'package:devadhwani/data/models/devotee_model.dart';
import 'package:devadhwani/data/models/lookup_models.dart';
import 'package:devadhwani/presentation/bloc/booking/create_booking_bloc.dart';
import 'package:devadhwani/presentation/bloc/lookup/lookup_bloc.dart';
import 'package:devadhwani/shared/enums/payment_method.dart';
import 'package:devadhwani/shared/enums/payment_status.dart';

void main() {
  group('PaymentStatus', () {
    test('parses backend values pending / partial / paid', () {
      expect(PaymentStatus.fromString('pending'), PaymentStatus.unpaid);
      expect(PaymentStatus.fromString('partial'), PaymentStatus.partiallyPaid);
      expect(PaymentStatus.fromString('paid'), PaymentStatus.paid);
    });

    test('apiValue round-trips', () {
      for (final s in PaymentStatus.values) {
        expect(PaymentStatus.fromString(s.apiValue), s);
      }
    });
  });

  test('BookingModel accepts a null contact_name', () {
    final booking = BookingModel.fromJson({
      'id': 1,
      'booking_number': 'BK-1',
      'contact_name': null,
      'payment_status': 'partial',
      'total_amount': '100.00',
      'paid_amount': '40.00',
      'balance_amount': '60.00',
    });
    expect(booking.contactName, '');
    expect(booking.displayContactName, '-');
    expect(booking.paymentStatus, PaymentStatus.partiallyPaid);
  });

  group('CreateBookingState contact rules', () {
    final base = CreateBookingState(poojaId: 1, unitAmount: 100);

    test('fully paid one-time booking needs no contact', () {
      final s = base.copyWith(paymentAmount: 100);
      expect(s.isContactRequired(), isFalse);
      expect(s.validationError, isNull);
    });

    test('balance left requires contact', () {
      final s = base.copyWith(paymentAmount: 50);
      expect(s.contactRequiredReasons(), ['partial payment']);
      expect(s.validationError, contains('Contact name and number'));
    });

    test('fully paid recurring booking still requires contact', () {
      final s = base.copyWith(
        frequency: 'daily',
        endDate: DateTime.now().add(const Duration(days: 2)),
      );
      final paid = s.copyWith(paymentAmount: s.totalAmount);
      expect(paid.contactRequiredReasons(), ['recurring poojas']);
      expect(paid.validationError, contains('recurring poojas'));
    });

    test('prasadam requires contact and delivery address', () {
      final s = base.copyWith(
        paymentAmount: 100,
        prasadamRequired: true,
        contactName: 'Ravi',
        contactNumber: '9876543210',
      );
      expect(s.validationError, contains('Delivery address'));
      expect(s.copyWith(contactAddress: 'Thrissur').validationError, isNull);
    });

    test('invalid mobile number is rejected', () {
      final s = base.copyWith(
        paymentAmount: 100,
        contactName: 'Ravi',
        contactNumber: '1234567890',
      );
      expect(s.validationError, contains('valid 10-digit'));
    });

    test('end date can be cleared', () {
      final s = base.copyWith(frequency: 'daily', endDate: DateTime(2027));
      expect(s.copyWith(clearEndDate: true).endDate, isNull);
    });
  });

  group('CreateBookingState occurrences (matches backend)', () {
    CreateBookingState rec(String f, DateTime start, DateTime end,
            {int? weeklyDay}) =>
        CreateBookingState(
          poojaId: 1,
          unitAmount: 100,
          frequency: f,
          startDate: start,
          endDate: end,
          weeklyDay: weeklyDay,
        );

    test('daily ignores the time of day on the start date', () {
      final s = rec('daily', DateTime(2027, 1, 1, 15, 30), DateTime(2027, 1, 3));
      expect(s.occurrences, 3);
    });

    test('weekly counts the chosen weekday in the range', () {
      // 2027-01-01 is a Friday; Fridays up to Jan 29 = 1, 8, 15, 22, 29
      expect(rec('weekly', DateTime(2027, 1, 1), DateTime(2027, 1, 29))
          .occurrences, 5);
      // Sundays (0) between Jan 1 and Jan 29 = 3, 10, 17, 24
      expect(
          rec('weekly', DateTime(2027, 1, 1), DateTime(2027, 1, 29),
                  weeklyDay: 0)
              .occurrences,
          4);
    });

    test('monthly counts whole months plus the first', () {
      expect(rec('monthly', DateTime(2027, 1, 15), DateTime(2027, 6, 15))
          .occurrences, 6);
      expect(rec('monthly', DateTime(2027, 1, 15), DateTime(2027, 6, 14))
          .occurrences, 5);
      expect(rec('monthly', DateTime(2027, 1, 31), DateTime(2027, 2, 28))
          .occurrences, 1);
    });
  });

  group('LookupLoaded payment helpers', () {
    LookupLoaded lookup(List<AccountModel> accounts) => LookupLoaded(
          deities: const [],
          poojas: const [],
          nakshatras: const [],
          accounts: accounts,
          loadedAt: DateTime(2027),
        );
    const cash = AccountModel(id: 1, accountType: 'cash', accountName: 'Cash');
    const bankA = AccountModel(
        id: 2, accountType: 'bank', accountName: 'SBI', isUpiAccount: true);
    const bankB = AccountModel(id: 3, accountType: 'bank', accountName: 'HDFC');

    test('UPI and Card only offered when an account supports them', () {
      expect(lookup([cash, bankB]).bookingPaymentMethods,
          [PaymentMethod.cash, PaymentMethod.bankTransfer]);
      expect(lookup([cash, bankA]).bookingPaymentMethods,
          [PaymentMethod.cash, PaymentMethod.upi, PaymentMethod.bankTransfer]);
    });

    test('accounts follow the payment method', () {
      final l = lookup([cash, bankA, bankB]);
      expect(l.accountsForMethod('cash'), [cash]);
      expect(l.accountsForMethod('upi'), [bankA]);
      expect(l.accountsForMethod('card'), isEmpty);
      expect(l.accountsForMethod('bank_transfer'), [bankA, bankB]);
    });

    test('bank transfer pre-selects only a single bank account', () {
      expect(lookup([cash, bankA, bankB])
          .defaultBookingAccountForMethod('bank_transfer'), isNull);
      expect(lookup([cash, bankB])
          .defaultBookingAccountForMethod('bank_transfer'), bankB);
      expect(lookup([cash, bankA]).defaultBookingAccountForMethod('cash'),
          cash);
    });
  });

  test('DevoteeModel reads the backend nakshathra fields', () {
    final d = DevoteeModel.fromJson({
      'id': 5,
      'name': 'Ravi',
      'nakshathra_id': 7,
      'nakshathra': {'id': 7, 'name': 'Rohini', 'malayalam_name': 'രോഹിണി'},
      'gothram': 'Kashyapa',
    });
    expect(d.nakshatraId, 7);
    expect(d.nakshatraName, 'Rohini');
    expect(d.nakshatraMalayalamName, 'രോഹിണി');
    expect(d.toJson()['nakshathra_id'], 7);
    expect(d.toJson().containsKey('nakshatra_id'), isFalse);
  });

  group('CreateBookingBloc', () {
    late CreateBookingBloc bloc;
    setUp(() => bloc = CreateBookingBloc(
          bookingRepository: _UnusedBookingRepository(),
          devoteeRepository: _UnusedDevoteeRepository(),
        ));
    tearDown(() => bloc.close());

    test('moving start date past the end date clears the end date', () async {
      bloc.add(const UpdateFrequency('daily'));
      bloc.add(UpdateDates(
          startDate: DateTime(2027, 1, 1), endDate: DateTime(2027, 1, 10)));
      bloc.add(UpdateDates(startDate: DateTime(2027, 1, 20)));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.startDate, DateTime(2027, 1, 20));
      expect(bloc.state.endDate, isNull);
    });

    test('switching to a pooja without required devotees keeps devotees',
        () async {
      bloc.add(const UpdatePoojaSelection(
          poojaId: 1, poojaName: 'A', unitAmount: 50, devoteeRequired: true));
      bloc.add(const AddManualBeneficiary(BeneficiaryInput(name: 'Ravi')));
      bloc.add(const UpdatePoojaSelection(
          poojaId: 2, poojaName: 'B', unitAmount: 50, devoteeRequired: false));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.beneficiaries.map((b) => b.name), ['Ravi']);
    });
  });

  test('BookingStatsModel parses GET /bookings/stats', () {
    final stats = BookingStatsModel.fromJson({
      'success': true,
      'data': {
        'today': {'bookings': 3, 'amount': '900.00', 'collected': 600},
        'month': {'bookings': 40, 'amount': 12000, 'collected': '9000.50'},
        'outstanding': {'count': 5, 'amount': '2999.50'},
      },
    });
    expect(stats.todayBookings, 3);
    expect(stats.todayCollected, 600);
    expect(stats.monthCollected, 9000.5);
    expect(stats.outstandingCount, 5);
    expect(stats.outstandingAmount, 2999.5);
  });

  test('PoojaModel reads deity, frequency, next date and booking count', () {
    final p = PoojaModel.fromJson({
      'id': 1,
      'name': 'Ganapathi Homam',
      'amount': '250.00',
      'deity_id': 4,
      'frequency': 'monthly',
      'next_pooja_date': '2027-02-10',
      'booking_count': 12,
    });
    expect(p.deityId, 4);
    expect(p.frequency, 'monthly');
    expect(p.nextPoojaDateTime, DateTime(2027, 2, 10));
    expect(p.bookingCount, 12);
  });

  test('nakshatra monthly pooja needs the first devotee nakshatra', () {
    final s = CreateBookingState(
      poojaId: 1,
      unitAmount: 100,
      frequency: 'monthly',
      monthlyType: 'nakshatra',
      startDate: DateTime(2027, 1, 1),
      endDate: DateTime(2027, 6, 1),
      contactName: 'Ravi',
      contactNumber: '9876543210',
      beneficiaries: const [BeneficiaryInput(name: 'Ravi')],
    );
    expect(s.validationError, contains('nakshatra'));
    final ok = s.copyWith(
        beneficiaries: const [BeneficiaryInput(name: 'Ravi', nakshathraId: 3)]);
    expect(ok.validationError, isNull);
  });

  group('CreateBookingBloc reset', () {
    test('Same Contact keeps contact details only', () async {
      final bloc = CreateBookingBloc(
        bookingRepository: _UnusedBookingRepository(),
        devoteeRepository: _UnusedDevoteeRepository(),
      );
      bloc.add(const UpdatePoojaSelection(
          poojaId: 1, poojaName: 'A', unitAmount: 50, devoteeRequired: false));
      bloc.add(const UpdateContactInfo(
          name: 'Ravi', phone: '9876543210', address: 'Thrissur'));
      bloc.add(const ResetBookingForm(keepContact: true));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.poojaId, isNull);
      expect(bloc.state.contactName, 'Ravi');
      expect(bloc.state.contactNumber, '9876543210');
      expect(bloc.state.contactAddress, 'Thrissur');
      bloc.add(const ResetBookingForm());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.contactName, '');
      await bloc.close();
    });
  });
}

class _UnusedBookingRepository implements BookingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _UnusedDevoteeRepository implements DevoteeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
