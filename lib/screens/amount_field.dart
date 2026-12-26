import 'package:flutter/widgets.dart';

import 'amount_format.dart';

/// Shows separators only while nobody types in it. During typing, a comma meant
/// as a decimal point could be mistaken for an added separator.
class AmountField {
  AmountField(this._amounts) {
    focus.addListener(_focusChanged);
  }

  final AmountFormat _amounts;
  final controller = TextEditingController();
  final focus = FocusNode();

  String get text => controller.text;

  int? get amount => _amounts.parse(text);

  bool get isTooLarge => _amounts.isTooLarge(text);

  void show(int amount) => controller.text = _amounts.formatForField(amount);

  void _focusChanged() {
    final amount = this.amount;
    if (amount == null || text.trim().isEmpty) return;
    if (focus.hasFocus) {
      _removeSeparators();
    } else {
      show(amount);
    }
  }

  void _removeSeparators() {
    int offsetWithoutSeparators(int offset) => offset < 0
        ? offset
        : _amounts.withoutSeparators(text.substring(0, offset)).length;
    final selection = controller.selection;
    controller.value = TextEditingValue(
      text: _amounts.withoutSeparators(text),
      selection: selection.copyWith(
        baseOffset: offsetWithoutSeparators(selection.baseOffset),
        extentOffset: offsetWithoutSeparators(selection.extentOffset),
      ),
    );
  }

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}
