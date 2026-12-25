import 'package:material_ui/material_ui.dart';

import 'amount_field.dart';
import 'problem_text.dart';

class PayerRow extends StatelessWidget {
  const PayerRow({
    super.key,
    required this.name,
    required this.dot,
    required this.field,
    this.problem,
    required this.autofocus,
    required this.onChanged,
  });

  final String name;
  final Widget dot;
  final AmountField field;
  final String? problem;
  final bool autofocus;
  final VoidCallback onChanged;

  static const _roomForProblem = 80.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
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
                      autofocus: autofocus,
                      textAlign: TextAlign.end,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      scrollPadding: EdgeInsets.fromLTRB(
                        20,
                        20,
                        20,
                        MediaQuery.textScalerOf(context).scale(_roomForProblem),
                      ),
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => onChanged(),
                      decoration: const InputDecoration(hintText: '0'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (problem case final problem?)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: ProblemText(problem),
          ),
      ],
    ),
  );
}
