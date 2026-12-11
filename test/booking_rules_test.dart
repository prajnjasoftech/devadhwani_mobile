import 'package:flutter_test/flutter_test.dart';
import 'package:devadhwani/data/models/booking_model.dart';
import 'package:devadhwani/presentation/bloc/booking/create_booking_bloc.dart';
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
}
