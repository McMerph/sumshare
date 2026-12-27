import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../currencies/currency_data.dart';
import '../currencies/find_currency.dart';
import '../domain/conversion_rate.dart';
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
    return AmountFormat._(currency, locale, prefix, suffix);
  }

  AmountFormat._(this._currency, String locale, this.prefix, this.suffix)
    : _whole = NumberFormat.decimalPattern(locale),
      _fraction = NumberFormat('0' * max(1, _currency.decimalPlaces), locale);

  static const _space = '\u00a0';
  static const _rateDecimalPlaces = 100;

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

  final GroupCurrency _currency;
  final NumberFormat _whole;
  final NumberFormat _fraction;

  final String prefix;
  final String suffix;

  int get _decimalPlaces => _currency.decimalPlaces;

  int get _minorUnitsInOne => minorUnitsInOne(_currency);

  String get _groupSeparator => _whole.symbols.GROUP_SEP;

  String format(int amount) => '$prefix${formatNumber(amount)}$suffix';

  String formatNumber(int amount) {
    final whole = _whole.format(amount ~/ _minorUnitsInOne);
    if (_decimalPlaces == 0) return whole;
    final fraction = _fraction.format(amount % _minorUnitsInOne);
    return '$whole${_whole.symbols.DECIMAL_SEP}$fraction';
  }

  String formatBalance(int balance) {
    final sign = switch (balance) {
      > 0 => '+',
      < 0 => '−',
      _ => '',
    };
    return '$sign${format(balance.abs())}';
  }

  String formatForField(int amount) => amount % _minorUnitsInOne == 0
      ? _whole.format(amount ~/ _minorUnitsInOne)
      : formatNumber(amount);

  String withoutSeparators(String text) => text.replaceAll(_groupSeparator, '');

  String get example => formatForField(12345 * _minorUnitsInOne ~/ 10);

  String get largest => format(largestAmountIn(_currency));

  int? parse(String text) {
    final parts = _partsOf(text, decimalPlaces: _decimalPlaces);
    if (parts == null || parts.whole.length > largestWholeDigits) return null;
    return int.parse('0${parts.whole}') * _minorUnitsInOne +
        int.parse('0${parts.fraction.padRight(_decimalPlaces, '0')}');
  }

  ConversionRate? parseRate(String text) {
    final parts = _partsOf(text, decimalPlaces: _rateDecimalPlaces);
    if (parts == null) return null;
    return ConversionRate(
      BigInt.parse('0${parts.whole}${parts.fraction}'),
      BigInt.from(10).pow(parts.fraction.length),
    );
  }

  String? formatTypedRate(String text) {
    final parts = _partsOf(text, decimalPlaces: _rateDecimalPlaces);
    if (parts == null) return null;
    final whole = parts.whole.isEmpty ? '0' : parts.whole;
    if (parts.fraction.isEmpty) return whole;
    return '$whole${_whole.symbols.DECIMAL_SEP}${parts.fraction}';
  }

  bool isTooLarge(String text) =>
      (_partsOf(text, decimalPlaces: _decimalPlaces)?.whole.length ?? 0) >
      largestWholeDigits;

  ({String whole, String fraction})? _partsOf(
    String text, {
    required int decimalPlaces,
  }) {
    final plain = _plain(text).trim();
    if (_wholeOf(plain) case final whole?) return (whole: whole, fraction: '');
    final match = RegExp('^(.*)([.,٫])(\\d{0,$decimalPlaces})\$')
        .firstMatch(plain);
    if (match == null || match[1]!.contains(match[2]!)) return null;
    final whole = _wholeOf(match[1]!);
    return whole == null ? null : (whole: whole, fraction: match[3]!);
  }

  String? _wholeOf(String plain) {
    final regionSeparator = _plain(_groupSeparator);
    for (final separator in {regionSeparator, ' '}) {
      final digits = plain.replaceAll(separator, '');
      if (!RegExp(r'^\d*$').hasMatch(digits)) continue;
      final hasSeparators = plain != digits;
      if (hasSeparators && digits.isEmpty) return null;
      if (hasSeparators && digits.length <= largestWholeDigits) {
        final grouped = _plain(_whole.format(int.parse(digits)))
            .replaceAll(regionSeparator, separator);
        if (plain != grouped) return null;
      }
      return digits.replaceFirst(RegExp('^0+'), '');
    }
    return null;
  }

  String _plain(String text) =>
      _withLatinDigits(text)
          .replaceAll(RegExp(r'\s'), ' ')
          .replaceAll("'", '’');

  String _withLatinDigits(String text) {
    final zero = _whole.symbols.ZERO_DIGIT.codeUnitAt(0);
    return text.replaceAllMapped(
      RegExp('[${String.fromCharCode(zero)}-${String.fromCharCode(zero + 9)}]'),
      (digit) => '${digit[0]!.codeUnitAt(0) - zero}',
    );
  }
}
