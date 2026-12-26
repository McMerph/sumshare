import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sumshare/currencies/currency_data.dart';
import 'package:sumshare/screens/amount_format.dart';

void main() {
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
