import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sumshare/currencies/currency_data.dart';
import 'package:sumshare/domain/group_currency.dart';
import 'package:sumshare/screens/amount_format.dart';

const us = 'US', germany = 'DE', india = 'IN', france = 'FR';
const egypt = 'EG', switzerland = 'CH';
const dollar = (code: 'USD', decimalPlaces: 2);

AmountFormat formatIn(
  WidgetTester tester,
  String region, [
  GroupCurrency currency = dollar,
]) {
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  tester.platformDispatcher.localeTestValue = Locale('en', region);
  return AmountFormat(currency);
}

void main() {
  testWidgets('a typed amount is read and shown with separators', (
    tester,
  ) async {
    for (final (region, text, amount, shown) in [
      (us, '0', 0, '0'),
      (us, '.', 0, '0'),
      (us, ',', 0, '0'),
      (us, '0.05', 5, '0.05'),
      (us, '0000000000012', 1200, '12'),
      (us, '12,50', 1250, '12.50'),
      (us, '1234', 123400, '1,234'),
      (us, '1 234', 123400, '1,234'),
      (us, '1,200', 120000, '1,200'),
      (us, '1,200.50', 120050, '1,200.50'),
      (us, '1234.5', 123450, '1,234.50'),
      (us, '1234,5', 123450, '1,234.50'),
      (us, '1 234,50', 123450, '1,234.50'),
      (us, '1234567.5', 123456750, '1,234,567.50'),
      (us, '999999999999.99', 99999999999999, '999,999,999,999.99'),
      (switzerland, '1’234.5', 123450, "1'234.50"),
      (germany, '12.50', 1250, '12,50'),
      (germany, '1234,5', 123450, '1.234,50'),
      (germany, '1234.5', 123450, '1.234,50'),
      (india, '1234567', 123456700, '12,34,567'),
      (france, '1234,5', 123450, '1\u202f234,50'),
      (egypt, '١٢٣٤', 123400, '١٬٢٣٤'),
    ]) {
      final amounts = formatIn(tester, region);
      final reason = '"$text" in $region';

      expect(amounts.parse(text), amount, reason: reason);
      expect(amounts.formatForField(amount), shown, reason: reason);
    }
  });

  testWidgets('an amount that could be a mistake is not read', (tester) async {
    final amounts = formatIn(tester, us);
    for (final text in [
      '1.200',
      '12.345',
      '-5',
      'ten',
      '1.200,50',
      '12,00,0',
      "12'50",
      '12 50',
      '1,234,56',
    ]) {
      expect(amounts.parse(text), isNull, reason: text);
      expect(amounts.isTooLarge(text), isFalse, reason: text);
    }
  });

  testWidgets('an amount with more than 12 whole digits is too large', (
    tester,
  ) async {
    final amounts = formatIn(tester, us);
    for (final text in ['1234567890123', '99,999,999,999,999,999,999,999']) {
      expect(amounts.parse(text), isNull, reason: text);
      expect(amounts.isTooLarge(text), isTrue, reason: text);
    }
  });

  testWidgets('a typed rate is read with all its decimals', (tester) async {
    for (final (region, text, numerator, denominator) in [
      (us, '', 0, 1),
      (us, '150', 150, 1),
      (us, '25,000', 25000, 1),
      (us, '0.92', 92, 100),
      (us, '0,92', 92, 100),
      (us, '.5', 5, 10),
      (us, '1.085', 1085, 1000),
      (us, '0.0000392157', 392157, 10000000000),
      (us, '1234567890123', 1234567890123, 1),
      (germany, '0.92', 92, 100),
      (germany, '25.000', 25000, 1),
    ]) {
      final rate = formatIn(tester, region).parseRate(text)!;
      final reason = '"$text" in $region';

      expect(
        (rate.numerator, rate.denominator),
        (BigInt.from(numerator), BigInt.from(denominator)),
        reason: reason,
      );
    }
  });

  testWidgets('a rate is shown as it was read, without thousands separators', (
    tester,
  ) async {
    for (final (region, text, shown) in [
      (us, '150', '150'),
      (us, '25,000', '25000'),
      (us, '0,92', '0.92'),
      (us, '.5', '0.5'),
      (us, '1,085', '1085'),
      (us, '0.3333333333333333333333', '0.3333333333333333333333'),
      (germany, '1.085', '1085'),
      (germany, '1.0850', '1,0850'),
    ]) {
      expect(
        formatIn(tester, region).formatTypedRate(text),
        shown,
        reason: '"$text" in $region',
      );
    }
  });

  testWidgets('a rate that could be a mistake is not read', (tester) async {
    final amounts = formatIn(tester, us);
    for (final text in ['-5', 'ten', '1/3', '1,234,56']) {
      expect(amounts.parseRate(text), isNull, reason: text);
    }
  });

  testWidgets('an amount is shown with its currency', (tester) async {
    for (final (region, code, decimalPlaces, amount, shown) in [
      (us, 'USD', 2, 123450, r'$1,234.50'),
      (us, 'JPY', 0, 1575, '¥1,575'),
      (us, 'KWD', 3, 1200, 'KWD\u00a01.200'),
      (us, 'CHF', 2, 9000, 'Fr.\u00a090.00'),
      (us, 'XYZ', 2, 9000, 'XYZ\u00a090.00'),
      (us, null, 2, 9000, '90.00'),
      (germany, 'EUR', 2, 123450, '1.234,50\u00a0€'),
    ]) {
      final amounts = formatIn(tester, region, (
        code: code,
        decimalPlaces: decimalPlaces,
      ));

      expect(amounts.format(amount), shown);
    }
  });

  void testInEveryRegion(
    String description,
    void Function(AmountFormat Function(int decimalPlaces) formatWith) check,
  ) {
    testWidgets('$description in every region', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final region in languageByRegion.keys) {
        tester.platformDispatcher.localeTestValue = Locale('en', region);
        check(
          (decimalPlaces) =>
              AmountFormat((code: null, decimalPlaces: decimalPlaces)),
        );
      }
    });
  }

  testInEveryRegion('a shown amount is read back as the same amount', (
    formatWith,
  ) {
    for (final decimalPlaces in [0, 2, 3]) {
      final amounts = formatWith(decimalPlaces);
      for (final amount in [0, 5, 100, 1050, 120000, 123456, 1234567890]) {
        final shown = amounts.formatForField(amount);

        expect(amounts.parse(shown), amount, reason: shown);
        expect(
          amounts.parse(amounts.withoutSeparators(shown)),
          amount,
          reason: '$shown without separators',
        );
      }
    }
  });

  testInEveryRegion('two digits after a separator are never read as part of '
      'a whole number', (formatWith) {
    for (final separator in ['.', ',', ' ', "'", '’', '٬', '٫']) {
      final text = '12${separator}50';

      expect(formatWith(2).parse(text), anyOf(1250, isNull), reason: text);
    }
  });

  testInEveryRegion('three digits after a separator are never read as cents', (
    formatWith,
  ) {
    for (final separator in ['.', ',', ' ', "'", '’', '٬', '٫']) {
      final text = '1${separator}200';

      expect(formatWith(2).parse(text), anyOf(120000, isNull), reason: text);
    }
  });
}
