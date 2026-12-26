import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'amount_field.dart';
import 'amount_format.dart';
import 'large_amount_row.dart';

class LargeAmountField extends StatelessWidget {
  const LargeAmountField({
    super.key,
    required this.field,
    required this.amounts,
    this.problem,
    required this.autofocus,
    required this.onChanged,
  });

  final AmountField field;
  final AmountFormat amounts;
  final String? problem;
  final bool autofocus;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
    excludeFromSemantics: true,
    onTap: field.showKeyboard,
    child: ListenableBuilder(
      listenable: field.focus,
      builder: (context, child) => InputDecorator(
        isFocused: field.focus.hasFocus,
        decoration: InputDecoration(
          errorText: problem,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: child,
      ),
      child: LargeAmountRow(
        amounts: amounts,
        number: IntrinsicWidth(
          child: Semantics(
            label: AppLocalizations.of(context).amount,
            child: TextField(
              controller: field.controller,
              focusNode: field.focus,
              autofocus: autofocus,
              style: largeAmountStyle,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => onChanged(),
              decoration: const InputDecoration(
                hintText: '0',
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
