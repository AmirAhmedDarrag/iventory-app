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

/// Reads "12", "12.5" or "12,50" (Western or Arabic-Indic digits) as hundredths:
/// pounds to piasters, or percent to basis points. Null when it is not a number
/// with at most two decimals.
int? parseHundredths(String text) {
  final western = text.trim().replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}').replaceAll(RegExp('[,٫]'), '.');
  final match = RegExp(r'^(\d{1,12})(?:\.(\d{1,2}))?$').firstMatch(western);
  if (match == null) return null;
  return int.parse(match[1]!) * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
}

/// The reverse of [parseHundredths], always with two decimals.
String formatHundredths(int value) =>
    '${value < 0 ? '-' : ''}${value.abs() ~/ 100}.${(value.abs() % 100).toString().padLeft(2, '0')}';

/// For reading, not for editing: 84,890.40. A field shows [formatHundredths],
/// where a comma is typed as the decimal point.
String formatMoney(int value) =>
    formatHundredths(value).replaceAllMapped(RegExp(r'\d(?=(\d{3})+\.)'), (m) => '${m[0]},');
