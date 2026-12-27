import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'participant_dot.dart';
import 'problem_text.dart';
import 'starting_amount_input.dart';
import 'starting_choice.dart';
import 'steady_chip.dart';
import 'typed_starting_balances.dart';
import 'width_of_text.dart';

const _paddingAndArrow = 40.0;
const _paddingAndCheckMark = 32.0;
const _gap = 4.0;
const _dotWidth = 32.0 + 8;

/// Lines the text up with the text inside the fields of the other rows.
const _calculatedPadding = EdgeInsetsDirectional.fromSTEB(12, 10, 15, 10);

class StartingBalanceRow extends StatelessWidget {
  const StartingBalanceRow({
    super.key,
    required this.name,
    required this.position,
    required this.amounts,
    required this.balance,
    required this.amountWidth,
    this.typed,
    this.isAuto = false,
    this.problem,
    this.onChanged,
    this.onAuto,
  });

  final String name;
  final int position;
  final AmountFormat amounts;

  final int? balance;
  final double amountWidth;

  final TypedBalance? typed;
  final bool isAuto;
  final String? problem;
  final void Function([VoidCallback? change])? onChanged;
  final VoidCallback? onAuto;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final typed = this.typed;
    final autoWidth = _paddingAndCheckMark + widthOfText(texts.auto, context);
    final directionWidth =
        _paddingAndArrow +
        [
          for (final text in [texts.owes, texts.isOwed])
            widthOfText(text, context),
        ].max;
    final isEditable = typed != null && !isAuto;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final controls = [
            SizedBox(
              width: directionWidth,
              child: isEditable
                  ? StartingChoice(
                      label: name,
                      chosen: typed.isOwed,
                      textByChoice: {false: texts.owes, true: texts.isOwed},
                      onChosen: (isOwed) =>
                          onChanged!(() => typed.isOwed = isOwed),
                    )
                  : _CalculatedText(switch (balance) {
                      null || 0 => '',
                      > 0 => texts.isOwed,
                      _ => texts.owes,
                    }),
            ),
            SizedBox(
              width: amountWidth,
              child: isEditable
                  ? StartingAmountInput(
                      label: name,
                      field: typed.field,
                      hint: amounts.formatNumber(0),
                      onChanged: onChanged!,
                    )
                  : _CalculatedText(switch (balance) {
                      null => '',
                      final balance => amounts.formatNumber(balance.abs()),
                    }, alignment: AlignmentDirectional.centerEnd),
            ),
            if (typed != null)
              SizedBox(
                width: autoWidth,
                child: SteadyChip(
                  label: texts.auto,
                  semanticsLabel: texts.autoNamed(name),
                  tooltip: texts.autoExplanation,
                  focus: typed.autoFocus,
                  isNarrow: true,
                  isSelected: isAuto,
                  onChanged: (_) {
                    if (!isAuto) onAuto!();
                  },
                ),
              ),
          ];
          final controlsWidth =
              directionWidth +
              amountWidth +
              (typed == null ? 0 : autoWidth) +
              _gap * (controls.length - 1);
          final fitsOneLine =
              widthOfText(name, context) + _gap + controlsWidth <=
              constraints.maxWidth - _dotWidth;
          final shownName = ExcludeSemantics(
            excluding: isEditable,
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          );
          final dot = ParticipantDot(name: name, position: position);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: [
              Row(
                spacing: _gap,
                children: [
                  dot,
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 8 - _gap,
                      ),
                      child: shownName,
                    ),
                  ),
                  if (fitsOneLine) ...controls,
                ],
              ),
              if (!fitsOneLine)
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: _gap,
                  runSpacing: _gap,
                  children: controls,
                ),
              if (problem case final problem?)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ProblemText(problem),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CalculatedText extends StatelessWidget {
  const _CalculatedText(
    this.text, {
    this.alignment = AlignmentDirectional.centerStart,
  });

  final String text;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _calculatedPadding,
    child: Align(
      alignment: alignment,
      heightFactor: 1,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      ),
    ),
  );
}
