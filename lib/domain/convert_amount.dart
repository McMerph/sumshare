import 'conversion_rate.dart';
import 'refusal.dart';

int convertAmount(
  int amount, {
  required ConversionRate minorUnitRate,
  required int largestAmount,
}) {
  final ConversionRate(:numerator, :denominator) = minorUnitRate;
  final roundedHalfUp =
      (BigInt.from(amount) * numerator * BigInt.two + denominator) ~/
      (denominator * BigInt.two);
  if (roundedHalfUp > BigInt.from(largestAmount)) {
    throw const ChangeRefusedException(RefusalReason.amountTooLarge);
  }
  return roundedHalfUp == BigInt.zero ? 1 : roundedHalfUp.toInt();
}
