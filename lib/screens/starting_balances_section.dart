import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'section_heading.dart';
import 'starting_balance_row.dart';
import 'starting_debt_row.dart';
import 'typed_group.dart';
import 'typed_participant.dart';
import 'typed_starting_balances.dart';
import 'width_of_text.dart';

const _smallestAmountWidth = 78.0;
const _largestAmountWidth = 160.0;
const _amountPadding = 24.0;

class StartingBalancesSection extends StatelessWidget {
  const StartingBalancesSection({
    super.key,
    required this.typed,
    required this.onChanged,
  });

  final TypedGroup typed;
  final void Function([VoidCallback? change]) onChanged;

  void _changeIfReadable(VoidCallback change) {
    onChanged();
    if (!typed.goToUnreadable()) onChanged(change);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final startingBalances = typed.startingBalances;
    final amounts = AmountFormat(typed.currency);
    final isReadOnly = typed.needsRate;
    final converted = isReadOnly ? typed.convertedStartingBalances : null;
    final balanceByParticipant = {
      for (final participant in typed.namedParticipants)
        participant: isReadOnly
            ? (converted?[participant])
            : startingBalances.balanceOf(participant),
    };
    final showsDebts =
        !isReadOnly &&
        startingBalances.view == StartingBalancesView.whoOwesWhom;
    final amountWidth = _amountWidth(context, [
      for (final balance in balanceByParticipant.values) ?balance?.abs(),
      if (showsDebts)
        for (final debt in startingBalances.debts) ?debt.field.amount,
    ]);

    String? problemOf(TypedParticipant participant) {
      if (isReadOnly) return null;
      if (startingBalances.isTooLarge(participant)) {
        return texts.amountTooLarge(amounts.largest);
      }
      if (showsDebts || participant == startingBalances.auto) return null;
      return startingBalances
          .typedBalanceOf(participant)
          .field
          .problemIn(texts);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(title: texts.startingBalances),
        const SizedBox(height: 8),
        if (!isReadOnly) ...[
          SegmentedButton<StartingBalancesView>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: StartingBalancesView.balances,
                label: Text(texts.balances),
              ),
              ButtonSegment(
                value: StartingBalancesView.whoOwesWhom,
                label: Text(texts.whoOwesWhom, textAlign: TextAlign.center),
              ),
            ],
            selected: {startingBalances.view},
            onSelectionChanged: (views) => _changeIfReadable(
              () => startingBalances.showView(views.single),
            ),
          ),
          const SizedBox(height: 12),
        ],
        for (final (position, participant) in typed.participants.indexed)
          if (participant.name.isNotEmpty)
            StartingBalanceRow(
              key: ObjectKey(participant),
              name: participant.name,
              position: position,
              amounts: amounts,
              balance: balanceByParticipant[participant],
              amountWidth: amountWidth,
              typed: isReadOnly || showsDebts
                  ? null
                  : startingBalances.typedBalanceOf(participant),
              isAuto: participant == startingBalances.auto,
              problem: problemOf(participant),
              onChanged: onChanged,
              onAuto: () => _changeIfReadable(
                () => startingBalances.chooseAuto(participant),
              ),
            ),
        if (showsDebts) ...[
          const SizedBox(height: 8),
          SectionHeading(title: texts.debts),
          const SizedBox(height: 8),
          for (final debt in startingBalances.debts)
            StartingDebtRow(
              key: ObjectKey(debt),
              debt: debt,
              participants: typed.participants,
              amounts: amounts,
              amountWidth: amountWidth,
              problem: debt == startingBalances.debtWithoutAmount
                  ? texts.amountMissing
                  : debt.field.problemIn(texts),
              onChanged: onChanged,
              onRemove: () =>
                  onChanged(() => startingBalances.removeDebt(debt)),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () {
                onChanged(startingBalances.addDebt);
                startingBalances.debts.last.field.focus.requestFocus();
              },
              icon: const Icon(Icons.add),
              label: Text(texts.addDebt),
            ),
          ),
        ],
      ],
    );
  }

  double _amountWidth(BuildContext context, List<int> shown) {
    final amounts = AmountFormat(typed.currency);
    final scaler = MediaQuery.textScalerOf(context);
    final widest = [
      for (final amount in shown)
        widthOfText(amounts.formatNumber(amount), context) + _amountPadding,
    ].maxOrNull;
    return (widest ?? 0).clamp(
      scaler.scale(_smallestAmountWidth),
      scaler.scale(_largestAmountWidth),
    );
  }
}
