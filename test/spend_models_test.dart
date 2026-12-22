import 'package:devadhwani/data/models/expense_model.dart';
import 'package:devadhwani/data/models/purchase_model.dart';
import 'package:devadhwani/data/models/spend_shared.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('purchase parses Laravel decimal strings and relations', () {
    final p = PurchaseModel.fromJson({
      'id': 7,
      'purchase_number': 'TMP/PUR/202612/0001',
      'purchase_date': '2026-12-22T00:00:00.000000Z',
      'vendor_id': 2,
      'vendor': {'id': 2, 'name': 'RMR Florist'},
      'category_id': 3,
      'category': {'id': 3, 'name': 'Flowers'},
      'purpose_id': 4,
      'purpose': {'id': 4, 'name': 'Daily Use'},
      'item_description': 'Jasmine',
      'quantity': '2.00',
      'unit': 'kg',
      'unit_price': '150.00',
      'total_amount': '300.00',
      'payment_status': 'partial',
      'paid_amount': '100.00',
      'account': {'id': 1, 'account_name': 'Cash'},
      'bill_number': 'B-1',
    });
    expect(p.totalAmount, 300);
    expect(p.balanceAmount, 200);
    expect(p.vendorName, 'RMR Florist');
    expect(p.accountName, 'Cash');
    expect(p.billNumber, 'B-1');
    expect(p.purchaseDate, DateTime(2026, 12, 22));
  });

  test('expense parses and stats read nested numbers', () {
    final e = ExpenseModel.fromJson({
      'id': 1,
      'expense_number': 'X',
      'expense_date': '2026-12-01',
      'category_id': 1,
      'description': 'Electricity',
      'amount': '1200.50',
      'paid_amount': null,
      'payment_status': 'pending',
    });
    expect(e.amount, 1200.5);
    expect(e.balanceAmount, 1200.5);

    final s = SpendStats.fromJson({
      'success': true,
      'data': {
        'today': {'count': 1, 'total': '10.00'},
        'month': {'count': 3, 'total': 90, 'paid': '40.00'},
        'pending': {'count': 2, 'amount': '50.00'},
      },
    });
    expect(s.monthTotal, 90);
    expect(s.pendingAmount, 50);
  });

  test('purchase request leaves payment out when editing', () {
    final json = PurchaseRequest(
      purchaseDate: DateTime(2026, 12, 22),
      vendorId: 1,
      categoryId: 1,
      purposeId: 1,
      itemDescription: 'x',
      quantity: 1,
      unitPrice: 5,
      paymentStatus: 'pending',
    ).toJson();
    expect(json['purchase_date'], '2026-12-22');
    expect(json.containsKey('paid_amount'), isFalse);
    expect(json.containsKey('account_id'), isFalse);
  });
}
