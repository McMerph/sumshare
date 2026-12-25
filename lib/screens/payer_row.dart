import 'package:material_ui/material_ui.dart';

import 'amount_field.dart';
import 'amount_format.dart';

class PayerRow extends StatelessWidget {
  const PayerRow({
    super.key,
    required this.name,
    required this.dot,
    required this.field,
    required this.amounts,
    required this.isLast,
    required this.onChanged,
  });

  final String name;
  final Widget dot;
  final AmountField field;
  final AmountFormat amounts;
  final bool isLast;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      spacing: 10,
      children: [
        dot,
        Expanded(
          child: ExcludeSemantics(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Semantics(
                label: name,
                child: TextField(
                  controller: field.controller,
                  focusNode: field.focus,
                  textAlign: TextAlign.end,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: isLast
                      ? TextInputAction.done
                      : TextInputAction.next,
                  onChanged: (_) => onChanged(),
                  decoration: const InputDecoration(hintText: '0'),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
