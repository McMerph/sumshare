import 'currency.dart';
import 'currency_data.dart';

final _currencyByCode = {
  for (final currency in currencies) currency.code: currency,
};

Currency? currencyWithCode(String? code) => _currencyByCode[code];

Currency? currencyUsedIn(String? regionCode) =>
    currencyWithCode(currencyCodeByRegion[regionCode]);
