import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'ask_first.dart';

Future<bool> askToDeleteGroup(BuildContext context, Group group) {
  final texts = AppLocalizations.of(context);
  return askFirst(
    context,
    question: texts.deleteGroupQuestion(group.name),
    explanation: switch ((group.expenses.length, group.repayments.length)) {
      (0, 0) => texts.cannotBeUndone,
      (final expenseCount, 0) => texts.deletesExpenses(expenseCount),
      (0, final repaymentCount) => texts.deletesRepayments(repaymentCount),
      (final expenseCount, final repaymentCount) =>
        texts.deletesExpensesAndRepayments(expenseCount, repaymentCount),
    },
    no: texts.cancel,
    yes: texts.delete,
  );
}
