import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'participant_dot.dart';
import 'shown_name.dart';

class PayerChips extends StatelessWidget {
  const PayerChips({
    super.key,
    required this.group,
    required this.payerId,
    required this.onTap,
  });

  final Group group;
  final int payerId;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final (position, participant) in group.participants.indexed)
          _Chip(
            dot: ParticipantDot(
              name: participant.name,
              position: position,
              isColored: participant.id == payerId,
            ),
            name: shownName(participant, group: group, texts: texts),
            isSelected: participant.id == payerId,
            onTap: () => onTap(participant.id),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.dot,
    required this.name,
    required this.isSelected,
    required this.onTap,
  });

  final Widget dot;
  final String name;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ChipTheme(
      data: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(
          color: isSelected ? colors.primary : colors.outlineVariant,
          width: 1.5,
        ),
        color: const WidgetStatePropertyAll(Colors.transparent),
        labelStyle: TextStyle(
          color: isSelected ? colors.onSurface : colors.onSurfaceVariant,
          fontSize: 16,
        ),
        showCheckmark: false,
      ),
      child: ChoiceChip(
        avatar: dot,
        label: Text(name, overflow: TextOverflow.ellipsis),
        selected: isSelected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
