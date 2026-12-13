import 'money.dart';

/// Amounts of one invoice line. Prices are tax-exclusive; rounding happens per
/// line, after the discount and then after the tax.
class LineAmounts {
  const LineAmounts._(this.gross, this.discount, this.tax, this.total);

  factory LineAmounts.of({
    required int unitPrice,
    required int quantity,
    int discount = 0,
    int taxRateBp = 0,
  }) {
    if (unitPrice < 0) throw ArgumentError.value(unitPrice, 'unitPrice');
    if (quantity <= 0) throw ArgumentError.value(quantity, 'quantity');
    if (taxRateBp < 0) throw ArgumentError.value(taxRateBp, 'taxRateBp');
    final gross = unitPrice * quantity;
    if (discount < 0 || discount > gross) {
      throw ArgumentError.value(discount, 'discount');
    }
    final tax = applyRate(gross - discount, taxRateBp);
    return LineAmounts._(gross, discount, tax, gross - discount + tax);
  }

  final int gross;
  final int discount;
  final int tax;
  final int total;
}

/// Totals are sums of the printed lines, so a document always adds up.
class InvoiceTotals {
  InvoiceTotals(Iterable<LineAmounts> lines)
      : subtotal = lines.fold(0, (s, l) => s + l.gross),
        discount = lines.fold(0, (s, l) => s + l.discount),
        tax = lines.fold(0, (s, l) => s + l.tax),
        total = lines.fold(0, (s, l) => s + l.total);

  final int subtotal;
  final int discount;
  final int tax;
  final int total;
}

/// Whether [discount] on [gross] stays within a limit in basis points.
/// Compared without rounding, so a limit cannot be exceeded by a fraction.
bool isDiscountAllowed({required int gross, required int discount, required int maxBp}) =>
    discount >= 0 && discount * 10000 <= gross * maxBp;
