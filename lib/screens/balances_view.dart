import 'package:material_ui/material_ui.dart';

import '../currencies/find_currency.dart';
import '../domain/group.dart';
import '../domain/suggested_repayments.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'keyboard_list.dart';
import 'participant_balance_tile.dart';
import 'settle_up.dart';

class BalancesView extends StatelessWidget {
  const BalancesView({
    super.key,
    required this.group,
    required this.onRecordRepayment,
    required this.onAddParticipants,
  });

  final Group group;
  final ValueChanged<SuggestedRepayment?> onRecordRepayment;
  final VoidCallback onAddParticipants;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final currency = currencyWithCode(group.currency.code);
    final amounts = AmountFormat(group.currency);
    return KeyboardList(
      autofocus: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (group.balanceByParticipantId[group.youId] case final yourBalance?)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Text(
              switch (yourBalance) {
                > 0 => texts.youAreOwed(amounts.format(yourBalance)),
                < 0 => texts.youOwe(amounts.format(-yourBalance)),
                _ => texts.youAreSettledUp,
              },
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w600,
                height: 1.15,
                letterSpacing: -.6,
              ),
            ),
          ),
        if (group.participants.isEmpty)
          _NoParticipants(onAdd: onAddParticipants),
        for (final participant in group.participants)
          ParticipantBalanceTile(group: group, participant: participant),
        if (group.participants.isNotEmpty)
          SettleUp(group: group, amounts: amounts, onRecord: onRecordRepayment),
        const Divider(indent: 16, endIndent: 16),
        ListTile(
          title: Text(
            currency?.nameIn(texts.localeName) ??
                group.currency.code ??
                texts.noCurrency,
          ),
          subtitle: Text(texts.currency),
          trailing: currency == null ? null : Text(currency.symbolAndCode),
        ),
      ],
    );
  }
}

class _NoParticipants extends StatelessWidget {
  const _NoParticipants({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Text(
            texts.addParticipantsToStart,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 16,
            ),
          ),
          FilledButton(onPressed: onAdd, child: Text(texts.addParticipants)),
        ],
      ),
    );
  }
}
