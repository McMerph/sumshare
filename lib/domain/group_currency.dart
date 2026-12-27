import 'dart:math';

typedef GroupCurrency = ({String? code, int decimalPlaces});

const GroupCurrency noCurrency = (code: null, decimalPlaces: 2);

GroupCurrency unlistedCurrency(String code) => (code: code, decimalPlaces: 0);

const largestWholeDigits = 12;

int minorUnitsInOne(GroupCurrency currency) =>
    pow(10, currency.decimalPlaces) as int;

int largestAmountIn(GroupCurrency currency) =>
    (pow(10, largestWholeDigits) as int) * minorUnitsInOne(currency) - 1;
