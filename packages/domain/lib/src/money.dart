/// Money is an integer number of piasters; rates are basis points.
/// Nothing in the product uses floating point for either.
library;

/// [numerator] / [denominator] rounded half away from zero.
int divideRounded(int numerator, int denominator) {
  if (denominator <= 0) throw ArgumentError.value(denominator, 'denominator');
  final q = (numerator.abs() * 2 + denominator) ~/ (denominator * 2);
  return numerator < 0 ? -q : q;
}

/// [rateBp] basis points of [amount].
int applyRate(int amount, int rateBp) => divideRounded(amount * rateBp, 10000);
