import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'participant_dot.dart';
import 'shown_name.dart';

class ParticipantField extends StatelessWidget {
  const ParticipantField({
    super.key,
    required this.label,
    required this.group,
    required this.chosenId,
    required this.leftOutId,
    required this.onChosen,
  });

  final String label;
  final Group group;
  final int chosenId;
  final int leftOutId;
  final ValueChanged<int> onChosen;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return MergeSemantics(
      child: DropdownButtonFormField<int>(
        initialValue: chosenId,
        isDense: false,
        isExpanded: true,
        borderRadius: BorderRadius.circular(12),
        dropdownColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final (position, participant) in group.participants.indexed)
            if (participant.id != leftOutId)
              DropdownMenuItem(
                // Without a key, Flutter fails when the other field changes who
                // is left out.
                key: ValueKey(participant.id),
                value: participant.id,
                child: Row(
                  spacing: 10,
                  children: [
                    ParticipantDot(name: participant.name, position: position),
                    Expanded(
                      child: Text(
                        shownName(participant, group: group, texts: texts),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
        ],
        onChanged: (participantId) => onChosen(participantId!),
      ),
    );
  }
}
