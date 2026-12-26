import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'ask_first.dart';

Future<bool> confirmOverpayment(
  BuildContext context, {
  required Group group,
  required Overpayment overpayment,
  required int fromId,
  required int toId,
  required int amount,
  required AmountFormat amounts,
}) {
  final texts = AppLocalizations.of(context);
  final limit = amounts.format(overpayment.limit);
  final extra = amounts.format(overpayment.extra);
  final hasLimit = overpayment.limit > 0;
  final String title;
  final String explanation;
  switch (overpayment.reason) {
    case OverpaymentReason.senderOwesLess:
      final name = group.participantWithId(fromId).name;
      (title, explanation) = switch ((
        isYou: fromId == group.youId,
        hasLimit: hasLimit,
      )) {
        (isYou: true, hasLimit: true) => (
          texts.youOweOnly(limit),
          texts.restPaidInAdvanceByYou(extra),
        ),
        (isYou: true, hasLimit: false) => (
          texts.youOweNothing,
          texts.allPaidInAdvanceByYou(extra),
        ),
        (isYou: false, hasLimit: true) => (
          texts.oneOwesOnly(name, limit),
          texts.restPaidInAdvanceByOne(extra, name),
        ),
        (isYou: false, hasLimit: false) => (
          texts.oneOwesNothing(name),
          texts.allPaidInAdvanceByOne(extra, name),
        ),
      };
    case OverpaymentReason.recipientIsOwedLess:
      final name = group.participantWithId(toId).name;
      (title, explanation) = switch ((
        isYou: toId == group.youId,
        hasLimit: hasLimit,
      )) {
        (isYou: true, hasLimit: true) => (
          texts.youAreOwedOnly(limit),
          texts.restIsTooMuchForYou(extra),
        ),
        (isYou: true, hasLimit: false) => (
          texts.youAreOwedNothing,
          texts.allIsTooMuchForYou(extra),
        ),
        (isYou: false, hasLimit: true) => (
          texts.oneIsOwedOnly(name, limit),
          texts.restIsTooMuchForOne(extra, name),
        ),
        (isYou: false, hasLimit: false) => (
          texts.oneIsOwedNothing(name),
          texts.allIsTooMuchForOne(extra, name),
        ),
      };
  }
  return askFirst(
    context,
    question: title,
    explanation: explanation,
    no: texts.changeAmount,
    yes: texts.recordAmount(amounts.format(amount)),
  );
}
