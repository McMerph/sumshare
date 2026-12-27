import 'package:flutter/widgets.dart';

import '../currencies/find_currency.dart';
import '../domain/conversion_rate.dart';
import '../domain/group_currency.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';

class TypedRate {
  final _numbers = AmountFormat(noCurrency);
  final controller = TextEditingController();
  final focus = FocusNode();
  var _isSwapped = false;

  String get example => _numbers.formatForField(92);

  ConversionRate? get rate {
    final typed = _numbers.parseRate(controller.text);
    return _isSwapped ? typed?.inverse : typed;
  }

  String? get shownRate => _numbers.formatTypedRate(controller.text);

  void start({required GroupCurrency from, required GroupCurrency to}) {
    final keepsMinorUnits =
        _isUnlistedWithoutDecimals(from) || _isUnlistedWithoutDecimals(to);
    final extraDecimalPlaces = keepsMinorUnits
        ? from.decimalPlaces - to.decimalPlaces
        : 0;
    _isSwapped = extraDecimalPlaces < 0;
    final number = '1${'0' * extraDecimalPlaces.abs()}';
    controller.value = TextEditingValue(
      text: number,
      selection: TextSelection(baseOffset: 0, extentOffset: number.length),
    );
  }

  static bool _isUnlistedWithoutDecimals(GroupCurrency currency) =>
      currency.code != null &&
      currency.decimalPlaces == 0 &&
      currencyWithCode(currency.code) == null;

  void swap() => _isSwapped = !_isSwapped;

  ({String left, String right}) unitNames(
    AppLocalizations texts, {
    required GroupCurrency from,
    required GroupCurrency to,
  }) {
    final (left, right) = _isSwapped ? (to, from) : (from, to);
    return (left: left.code ?? texts.unit, right: right.code ?? texts.unit);
  }

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}
