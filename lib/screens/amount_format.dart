import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../currencies/currency_data.dart';
import '../currencies/find_currency.dart';
import '../domain/group_currency.dart';

class AmountFormat {
  factory AmountFormat(GroupCurrency currency) {
    final locale = _localeOfDeviceRegion();
    final code = currency.code;
    final listed = currencyWithCode(code);
    final (prefix, suffix) = switch (listed) {
      final listed? => _aroundAmount(listed.symbol, locale),
      null => (code == null ? '' : '$code$_space', ''),
    };
    return AmountFormat._(currency.decimalPlaces, locale, prefix, suffix);
  }

  AmountFormat._(this._decimalPlaces, String locale, this.prefix, this.suffix)
    : _whole = NumberFormat.decimalPattern(locale),
      _fraction = NumberFormat('0' * max(1, _decimalPlaces), locale);

  static const _space = '\u00a0';

  static String _localeOfDeviceRegion() {
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    final region = device.countryCode;
    // An English phone in Germany has the locale en_DE, which intl doesn't
    // know. Amounts there look like the ones in German.
    final regionLanguage = languageByRegion[region];
    return [
      '${device.languageCode}_$region',
      '${regionLanguage}_$region',
      ?regionLanguage,
      device.languageCode,
    ].firstWhere(NumberFormat.localeExists, orElse: () => 'en');
  }

  static (String, String) _aroundAmount(String symbol, String locale) {
    final format = NumberFormat.currency(locale: locale, symbol: symbol);
    final endsWithLetter = RegExp(r'[^\p{S}\p{Z}]$', unicode: true);
    final startsWithLetter = RegExp(r'^[^\p{S}\p{Z}]', unicode: true);
    final prefix = format.positivePrefix;
    final suffix = format.positiveSuffix;
    return (
      endsWithLetter.hasMatch(prefix) ? '$prefix$_space' : prefix,
      startsWithLetter.hasMatch(suffix) ? '$_space$suffix' : suffix,
    );
  }

  final int _decimalPlaces;
  final NumberFormat _whole;
  final NumberFormat _fraction;

  final String prefix;
  final String suffix;

  int get _minorUnitsInOne => pow(10, _decimalPlaces) as int;

  String format(int amount) {
    final whole = _whole.format(amount ~/ _minorUnitsInOne);
    final fraction = _decimalPlaces == 0
        ? ''
        : _whole.symbols.DECIMAL_SEP +
              _fraction.format(amount % _minorUnitsInOne);
    return '$prefix$whole$fraction$suffix';
  }

  String formatBalance(int balance) {
    final sign = switch (balance) {
      > 0 => '+',
      < 0 => '−',
      _ => '',
    };
    return '$sign${format(balance.abs())}';
  }

  String formatForField(int amount) {
    final whole = '${amount ~/ _minorUnitsInOne}';
    final fraction = amount % _minorUnitsInOne;
    if (fraction == 0) return whole;
    final separator = _whole.symbols.DECIMAL_SEP == ',' ? ',' : '.';
    return '$whole$separator${'$fraction'.padLeft(_decimalPlaces, '0')}';
  }

  String get example => formatForField(12345 * _minorUnitsInOne ~/ 10);

  /// Refuses "1,200", which could mean 1200 or 1.20, unless the currency has
  /// three decimals.
  int? parse(String text) {
    final match = RegExp('^(\\d{0,12})(?:[.,٫](\\d{0,$_decimalPlaces}))?\$')
        .firstMatch(_withLatinDigits(text).replaceAll(RegExp(r'\s'), ''));
    if (match == null) return null;
    final fraction = (match[2] ?? '').padRight(_decimalPlaces, '0');
    return int.parse('0${match[1]}') * _minorUnitsInOne +
        int.parse('0$fraction');
  }

  String _withLatinDigits(String text) {
    final zero = _whole.symbols.ZERO_DIGIT.codeUnitAt(0);
    return text.replaceAllMapped(
      RegExp('[${String.fromCharCode(zero)}-${String.fromCharCode(zero + 9)}]'),
      (digit) => '${digit[0]!.codeUnitAt(0) - zero}',
    );
  }
}
