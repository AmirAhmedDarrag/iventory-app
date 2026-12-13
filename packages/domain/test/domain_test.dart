import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:test/test.dart';

void main() {
  test('rounds half away from zero', () {
    expect(divideRounded(5, 2), 3);
    expect(divideRounded(-5, 2), -3);
    expect(divideRounded(4, 3), 1);
    expect(applyRate(333, 1400), 47); // 46.62
    expect(() => divideRounded(1, 0), throwsArgumentError);
  });

  test('converts and splits units exactly', () {
    expect(toBaseQuantity(3, 24), 72);
    expect(splitBaseQuantity(50, 24), (whole: 2, remainder: 2));
    expect(() => toBaseQuantity(1, 0), throwsArgumentError);
  });

  test('line tax is computed after the discount and totals add up', () {
    final a = LineAmounts.of(unitPrice: 1050, quantity: 3, discount: 150, taxRateBp: 1400);
    expect((a.gross, a.discount, a.tax, a.total), (3150, 150, 420, 3420));
    final b = LineAmounts.of(unitPrice: 999, quantity: 1, taxRateBp: 1400);
    final totals = InvoiceTotals([a, b]);
    expect(totals.total, a.total + b.total);
    expect(totals.total, totals.subtotal - totals.discount + totals.tax);
  });

  test('rejects impossible lines', () {
    expect(() => LineAmounts.of(unitPrice: 100, quantity: 0), throwsArgumentError);
    expect(() => LineAmounts.of(unitPrice: 100, quantity: 1, discount: 101), throwsArgumentError);
  });

  test('a discount limit cannot be exceeded by a fraction', () {
    expect(isDiscountAllowed(gross: 999, discount: 49, maxBp: 500), isTrue);
    expect(isDiscountAllowed(gross: 999, discount: 50, maxBp: 500), isFalse);
  });

  test('roles get only their permissions', () {
    expect(Role.owner.permissions, Permission.values.toSet());
    expect(Role.representative.canUseDesktop, isFalse);
    expect(() => requirePermission(Role.storekeeper, Permission.financeManage), throwsA(isA<AccessDenied>()));
    expect(() => requirePermission(Role.manager, Permission.usersManage), throwsA(isA<AccessDenied>()));
  });

  test('an expired licence still lets the customer read and protect data', () {
    for (final state in [LicenseState.expired, LicenseState.revoked]) {
      expect(isAllowed(state, ProtectedAction.backup), isTrue);
      expect(isAllowed(state, ProtectedAction.receiveFieldUploads), isTrue);
      expect(isAllowed(state, ProtectedAction.createDocuments), isFalse);
      expect(isAllowed(state, ProtectedAction.pairDevices), isFalse);
    }
    expect(isAllowed(LicenseState.grace, ProtectedAction.postTransactions), isTrue);
  });
}
