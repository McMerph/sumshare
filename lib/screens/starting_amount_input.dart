import 'package:material_ui/material_ui.dart';

import 'amount_field.dart';

const startingFieldPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 10);

class StartingAmountInput extends StatelessWidget {
  const StartingAmountInput({
    super.key,
    required this.label,
    required this.field,
    required this.hint,
    required this.onChanged,
  });

  final String label;
  final AmountField field;
  final String hint;
  final VoidCallback onChanged;

  static const _roomForProblem = 80.0;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: TextField(
      controller: field.controller,
      focusNode: field.focus,
      textAlign: TextAlign.end,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      scrollPadding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.textScalerOf(context).scale(_roomForProblem),
      ),
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        hintText: hint,
        contentPadding: startingFieldPadding,
      ),
    ),
  );
}
