import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'closes_with_escape.dart';
import 'column_page.dart';
import 'problem_text.dart';
import 'theme.dart';

class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.saveLabel,
    required this.onSave,
    required this.isSaving,
    required this.hasChanges,
    required this.discardQuestion,
    this.problem,
    required this.child,
  });

  final String title;
  final String saveLabel;
  final VoidCallback onSave;
  final bool isSaving;

  final bool hasChanges;
  final String discardQuestion;
  final String? problem;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !hasChanges && !isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isSaving) _askToDiscard(context);
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter, control: true):
              onSave,
          const SingleActivator(LogicalKeyboardKey.enter, meta: true): onSave,
        },
        child: ClosesWithEscape(
          child: Scaffold(
            body: AbsorbPointer(
              absorbing: isSaving,
              child: SafeArea(
                minimum: paddingWithoutStatusBar,
                child: ColumnPage(
                  title: title,
                  leading: CloseButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  actions: [
                    FilledButton(onPressed: onSave, child: Text(saveLabel)),
                  ],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (problem case final problem?)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                          child: ProblemText(problem),
                        ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _askToDiscard(BuildContext context) async {
    final discards = await showDialog<bool>(
      context: context,
      builder: (context) {
        final texts = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(discardQuestion),
          content: Text(texts.typedTextWillBeLost),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(texts.keepEditing),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(texts.discard),
            ),
          ],
        );
      },
    );
    if ((discards ?? false) && context.mounted) Navigator.of(context).pop();
  }
}
