import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:test/test.dart';

void main() {
  hundredthsTests();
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
    expect(() => requirePermission(Role.storekeeper.permissions, Permission.financeManage), throwsA(isA<AccessDenied>()));
    expect(() => requirePermission(Role.manager.permissions, Permission.usersManage), throwsA(isA<AccessDenied>()));
  });

  test('what is chosen for staff holds what it needs, and nothing of the owner\'s', () {
    expect(staffPermissions([Permission.profitView, Permission.salesManage, Permission.usersManage]),
        {Permission.profitView, Permission.costsView, Permission.salesManage, Permission.salesView});
    expect(withoutPermission({Permission.costsView, Permission.profitView, Permission.stockView}, Permission.costsView),
        {Permission.stockView});
    for (final role in Role.staff) {
      expect(staffPermissions(role.permissions), role.permissions, reason: role.code);
    }
  });

  test('only a running licence opens the desktop', () {
    expect(LicenseState.values.where((s) => s.isActive), [LicenseState.valid, LicenseState.expiringSoon]);
  });
}

void hundredthsTests() {
  test('typed amounts become piasters without floating point', () {
    expect(['12', '12.5', '12,05', '١٢٫٥', '0.07'].map(parseHundredths), [1200, 1250, 1205, 1250, 7]);
    expect(['', '-1', '1.234', 'abc'].map(parseHundredths), everyElement(isNull));
    expect([0, 7, 1250, -305].map(formatHundredths), ['0.00', '0.07', '12.50', '-3.05']);
    expect([0, -305, 99999, 100000, 8489040, -123456789].map(formatMoney),
        ['0.00', '-3.05', '999.99', '1,000.00', '84,890.40', '-1,234,567.89']);
  });
}
