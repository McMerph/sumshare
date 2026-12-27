import 'package:material_ui/material_ui.dart';

/// A [ChoiceChip] that doesn't get wider when it's selected.
class SteadyChip extends StatelessWidget {
  const SteadyChip({
    super.key,
    required this.label,
    this.semanticsLabel,
    this.tooltip,
    this.focus,
    this.isNarrow = false,
    required this.isSelected,
    required this.onChanged,
  });

  final String label;
  final String? semanticsLabel;
  final String? tooltip;
  final FocusNode? focus;
  final bool isNarrow;
  final bool isSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = isSelected ? colors.onPrimary : colors.onSurfaceVariant;
    return ChoiceChip(
      showCheckmark: false,
      padding: isNarrow ? const EdgeInsets.symmetric(vertical: 8) : null,
      labelPadding: isNarrow ? const EdgeInsets.symmetric(horizontal: 6) : null,
      tooltip: tooltip,
      focusNode: focus,
      label: Stack(
        alignment: Alignment.center,
        children: [
          Visibility(
            visible: isSelected,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: isNarrow ? 4 : 6,
              children: [
                Icon(Icons.check, size: isNarrow ? 16 : 18, color: color),
                Flexible(child: Text(label, semanticsLabel: semanticsLabel)),
              ],
            ),
          ),
          if (!isSelected) Text(label, semanticsLabel: semanticsLabel),
        ],
      ),
      labelStyle: TextStyle(color: color),
      selected: isSelected,
      onSelected: onChanged,
    );
  }
}
