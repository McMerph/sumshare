import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'ask_first.dart';
import 'archive_note_dialog_field.dart';

Future<String?> askToContinue(
  BuildContext context, {
  required Group group,
  required int withoutId,
}) async {
  final texts = AppLocalizations.of(context);
  final amounts = AmountFormat(group.currency);
  final name = group.participantWithId(withoutId).name;
  final balance = group.summaryOf(withoutId).balance;
  final shareByParticipantId = group
      .shareOfBalance(withoutId)
      .shareByParticipantId;
  var note = '';
  final continues = await askFirst(
    context,
    question: texts.continueQuestion(name),
    explanation: texts.continueReason(name),
    details: [
      if (balance != 0) ...[
        Text(
          texts.balanceWillBeShared(
            name,
            _inOneLine(amounts.formatBalance(balance)),
            [
              for (final MapEntry(key: id, value: share)
                  in shareByParticipantId.entries)
                '${group.participantWithId(id).name}\u00a0'
                    '${_inOneLine(amounts.formatBalance(share))}',
            ].join(', '),
          ),
        ),
        Text(texts.balancesCanBeChanged),
      ],
      Text(texts.groupWillBeArchived),
      ArchiveNoteDialogField(onChanged: (typed) => note = typed),
    ],
    no: texts.cancel,
    yes: texts.continueInNewGroup,
  );
  return continues ? note : null;
}

// Without this, a line can end between the sign and the number.
String _inOneLine(String balance) =>
    balance.replaceFirstMapped(RegExp('^[+−]'), (sign) => '${sign[0]}\u2060');
