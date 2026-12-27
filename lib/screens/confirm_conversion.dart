import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'ask_first.dart';
import 'typed_group.dart';

Future<bool> confirmConversion(
  BuildContext context,
  Group group, {
  required TypedGroup typed,
}) async {
  if (!typed.needsRate ||
      group.convertsExactly(typed.currency, typed.rate.rate!)) {
    return true;
  }
  final texts = AppLocalizations.of(context);
  final (:left, :right) = typed.rate.unitNames(
    texts,
    from: group.currency,
    to: typed.currency,
  );
  return askFirst(
    context,
    question: texts.convertQuestion,
    explanation: texts.convertExplanation(
      '1 $left = ${typed.rate.shownRate} $right',
    ),
    no: texts.cancel,
    yes: texts.convert,
  );
}
