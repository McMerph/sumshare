import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'ask_first.dart';

Future<bool> askToDiscard(BuildContext context, {required String question}) {
  final texts = AppLocalizations.of(context);
  return askFirst(
    context,
    question: question,
    explanation: texts.typedTextWillBeLost,
    no: texts.keepEditing,
    yes: texts.discard,
  );
}
