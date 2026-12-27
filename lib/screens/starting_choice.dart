import 'package:material_ui/material_ui.dart';

import 'starting_amount_input.dart';

class StartingChoice<T extends Object> extends StatelessWidget {
  const StartingChoice({
    super.key,
    required this.label,
    required this.chosen,
    required this.textByChoice,
    required this.onChosen,
  });

  final String label;
  final T chosen;
  final Map<T, String> textByChoice;
  final ValueChanged<T> onChosen;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      label: label,
      child: DropdownButtonFormField<T>(
        initialValue: chosen,
        isDense: true,
        isExpanded: true,
        iconSize: 18,
        style: Theme.of(context).textTheme.bodyLarge,
        borderRadius: BorderRadius.circular(12),
        dropdownColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        decoration: const InputDecoration(contentPadding: startingFieldPadding),
        items: [
          for (final MapEntry(key: choice, value: text) in textByChoice.entries)
            DropdownMenuItem(
              // Without a key, Flutter fails when the list of choices changes.
              key: ValueKey(choice),
              value: choice,
              child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (choice) => onChosen(choice!),
      ),
    ),
  );
}
