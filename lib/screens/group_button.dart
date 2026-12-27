import 'package:material_ui/material_ui.dart';

import 'problem_text.dart';

class GroupButton extends StatelessWidget {
  const GroupButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isDestructive = false,
    this.looksDisabled = false,
    this.problem,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isDestructive;

  /// Gray, but a tap still works, so that it can show the [problem].
  final bool looksDisabled;
  final String? problem;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: switch ((looksDisabled, isDestructive)) {
                (true, _) => Theme.of(context).disabledColor,
                (_, true) => colors.error,
                _ => colors.onSurface,
              },
              minimumSize: const Size(0, 52),
            ),
            child: Text(label, textAlign: TextAlign.center),
          ),
          if (problem case final problem?) ProblemText(problem),
        ],
      ),
    );
  }
}
