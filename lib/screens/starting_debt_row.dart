import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'problem_text.dart';
import 'starting_amount_input.dart';
import 'starting_choice.dart';
import 'typed_participant.dart';
import 'typed_starting_balances.dart';
import 'width_of_text.dart';

const _gap = 4.0;
const _paddingAndArrow = 44.0;
const _removeSize = Size(36, 48);

class StartingDebtRow extends StatelessWidget {
  const StartingDebtRow({
    super.key,
    required this.debt,
    required this.participants,
    required this.amounts,
    required this.amountWidth,
    this.problem,
    required this.onChanged,
    required this.onRemove,
  });

  final TypedDebt debt;
  final List<TypedParticipant> participants;
  final AmountFormat amounts;
  final double amountWidth;
  final String? problem;
  final void Function([VoidCallback? change]) onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    String nameOf(TypedParticipant participant) =>
        participant.name.isEmpty ? texts.participantName : participant.name;

    Widget choice(
      TypedParticipant chosen, {
      required String label,
      required TypedParticipant leftOut,
      required void Function(TypedParticipant participant) choose,
    }) => Expanded(
      child: StartingChoice(
        label: label,
        chosen: chosen,
        textByChoice: {
          for (final participant in participants)
            if (participant != leftOut &&
                (participant.name.isNotEmpty || participant == chosen))
              participant: nameOf(participant),
        },
        onChosen: (participant) => onChanged(() => choose(participant)),
      ),
    );

    final names = [
      choice(
        debt.from,
        label: texts.repaymentFrom,
        leftOut: debt.to,
        choose: (participant) => debt.from = participant,
      ),
      Text(texts.owesInDebt),
      choice(
        debt.to,
        label: texts.repaymentTo,
        leftOut: debt.from,
        choose: (participant) => debt.to = participant,
      ),
    ];
    final amount = SizedBox(
      width: amountWidth,
      child: StartingAmountInput(
        label: texts.amount,
        field: debt.field,
        hint: amounts.formatNumber(0),
        onChanged: onChanged,
      ),
    );
    final remove = IconButton(
      onPressed: onRemove,
      tooltip: texts.removeDebt,
      style: IconButton.styleFrom(
        fixedSize: _removeSize,
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Icon(Icons.close),
    );
    final widestName = [
      for (final participant in [debt.from, debt.to])
        widthOfText(nameOf(participant), context),
    ].reduce((first, second) => first > second ? first : second);
    final widthOfOneLine =
        2 * (widestName + _paddingAndArrow) +
        widthOfText(texts.owesInDebt, context) +
        amountWidth +
        _removeSize.width +
        4 * _gap;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            if (widthOfOneLine <= constraints.maxWidth)
              Row(spacing: _gap, children: [...names, amount, remove])
            else ...[
              Row(spacing: _gap, children: names),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: _gap,
                children: [
                  Flexible(child: amount),
                  remove,
                ],
              ),
            ],
            if (problem case final problem?) ProblemText(problem),
          ],
        ),
      ),
    );
  }
}
