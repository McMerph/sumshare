import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'ask_to_discard.dart';
import 'closes_with_escape.dart';
import 'column_page.dart';
import 'keyboard_list.dart';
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
  final VoidCallback? onSave;
  final bool isSaving;

  final bool hasChanges;
  final String discardQuestion;
  final String? problem;

  final Widget child;

  bool get _isReadOnly => onSave == null;

  static const _padding = EdgeInsets.fromLTRB(16, 12, 16, 24);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !hasChanges && !isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isSaving) _askToDiscard(context);
      },
      child: CallbackShortcuts(
        bindings: {
          if (onSave case final onSave?) ...{
            const SingleActivator(LogicalKeyboardKey.enter, control: true):
                onSave,
            const SingleActivator(LogicalKeyboardKey.enter, meta: true): onSave,
          },
        },
        child: ClosesWithEscape(
          child: Scaffold(
            body: AbsorbPointer(
              absorbing: isSaving,
              child: ExcludeFocus(
                excluding: isSaving,
                child: _HidesKeyboard(
                  child: SafeArea(
                    minimum: paddingWithoutStatusBar,
                    child: ColumnPage(
                      title: title,
                      leading: CloseButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      actions: [
                        if (!_isReadOnly)
                          FilledButton(
                            onPressed: onSave,
                            child: Text(saveLabel),
                          ),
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
                            child: _isReadOnly
                                ? KeyboardList(
                                    autofocus: true,
                                    padding: _padding,
                                    children: [
                                      IgnorePointer(
                                        child: ExcludeFocus(child: child),
                                      ),
                                    ],
                                  )
                                : SingleChildScrollView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: _padding,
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
        ),
      ),
    );
  }

  Future<void> _askToDiscard(BuildContext context) async {
    final discards = await askToDiscard(context, question: discardQuestion);
    if (discards && context.mounted) Navigator.of(context).pop();
  }
}

class _HidesKeyboard extends StatelessWidget {
  const _HidesKeyboard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    void hideKeyboard() => FocusScope.of(context).focusedChild?.unfocus();
    return NotificationListener<ScrollStartNotification>(
      onNotification: (scroll) {
        final isFormScrolled = scroll.depth == 0;
        if (isFormScrolled && scroll.dragDetails != null) hideKeyboard();
        return false;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: hideKeyboard,
        child: child,
      ),
    );
  }
}
