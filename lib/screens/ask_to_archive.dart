import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'amount_text.dart';
import 'ask_first.dart';
import 'archive_note_dialog_field.dart';

Future<String?> askToArchive(BuildContext context, Group group) async {
  final unsettled = [
    for (final participant in group.participants)
      if (group.balanceByParticipantId[participant.id]! case final balance
          when balance != 0)
        (name: participant.name, balance: balance),
  ];
  final texts = AppLocalizations.of(context);
  final amounts = AmountFormat(group.currency);
  var note = '';
  final archives = await askFirst(
    context,
    question: texts.archiveQuestion(group.name),
    explanation: unsettled.isEmpty ? null : texts.debtsNotSettled,
    details: [
      for (final (:name, :balance) in unsettled)
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                balance > 0 ? texts.oneIsOwed(name) : texts.oneOwes(name),
              ),
            ),
            AmountText(amounts.format(balance.abs()), maxWidth: 140),
          ],
        ),
      ArchiveNoteDialogField(onChanged: (typed) => note = typed),
    ],
    no: texts.cancel,
    yes: texts.archive,
  );
  return archives ? note : null;
}
