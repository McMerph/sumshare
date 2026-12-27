import 'group_currency.dart';

/// How much one unit of the old currency is worth in the new one. As a fraction,
/// a rate entered the other way round stays exact.
class ConversionRate {
  const ConversionRate(this.numerator, this.denominator);

  static final one = ConversionRate(BigInt.one, BigInt.one);

  final BigInt numerator;
  final BigInt denominator;

  bool get isPositive => numerator > BigInt.zero && denominator > BigInt.zero;

  bool get isOne => numerator == denominator;

  ConversionRate betweenMinorUnits({
    required GroupCurrency from,
    required GroupCurrency to,
  }) => ConversionRate(
    numerator * BigInt.from(minorUnitsInOne(to)),
    denominator * BigInt.from(minorUnitsInOne(from)),
  );

  bool isExact({required int before, required int after}) =>
      BigInt.from(before) * numerator == BigInt.from(after) * denominator;

  ConversionRate get inverse => ConversionRate(denominator, numerator);
}
