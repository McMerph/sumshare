import 'package:material_ui/material_ui.dart';

import '../domain/refusal.dart';
import '../l10n/app_localizations.dart';
import 'section_heading.dart';
import 'typed_participant.dart';
import 'typed_participant_row.dart';

typedef ParticipantProblem = ({
  TypedParticipant participant,
  RefusalReason reason,
});

class TypedParticipantList extends StatelessWidget {
  const TypedParticipantList({
    super.key,
    required this.participants,
    required this.you,
    required this.problem,
    required this.onChanged,
    required this.onAdd,
    required this.onRemove,
    this.cannotRemoveYet,
    required this.onYouChanged,
  });

  final List<TypedParticipant> participants;
  final TypedParticipant? you;
  final ParticipantProblem? problem;
  final VoidCallback onChanged;
  final VoidCallback onAdd;
  final ValueChanged<TypedParticipant> onRemove;
  final bool Function(TypedParticipant participant)? cannotRemoveYet;
  final ValueChanged<TypedParticipant?> onYouChanged;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    bool cannotRemoveYet(TypedParticipant participant) =>
        this.cannotRemoveYet?.call(participant) ?? false;
    final problemText = switch (problem?.reason) {
      null => null,
      RefusalReason.nameEmpty => texts.participantNameEmpty,
      RefusalReason.participantInUse
          when cannotRemoveYet(problem!.participant) =>
        texts.saveChangesFirst,
      RefusalReason.participantInUse => texts.participantInRecords,
      _ => texts.nameRepeated,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(title: texts.participants),
        const SizedBox(height: 8),
        for (final (position, participant) in participants.indexed)
          TypedParticipantRow(
            key: ObjectKey(participant),
            participant: participant,
            position: position,
            isYou: participant == you,
            problem: participant == problem?.participant ? problemText : null,
            onChanged: onChanged,
            onSubmitted: position + 1 < participants.length
                ? participants[position + 1].focus.requestFocus
                : null,
            onRemove: () => onRemove(participant),
            removeLooksDisabled: cannotRemoveYet(participant),
            onYouChanged: (isYou) => onYouChanged(isYou ? participant : null),
          ),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: Text(texts.addParticipant),
        ),
      ],
    );
  }
}
