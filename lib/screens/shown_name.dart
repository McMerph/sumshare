import '../domain/group.dart';
import '../domain/participant.dart';
import '../l10n/app_localizations.dart';

String shownName(
  Participant participant, {
  required Group group,
  required AppLocalizations texts,
}) => participant.id == group.youId ? texts.you : participant.name;

String shownNames(
  Iterable<int> participantIds, {
  required Group group,
  required AppLocalizations texts,
  required String textForYou,
}) {
  final names = [
    if (participantIds.contains(group.youId)) textForYou,
    for (final participant in group.participants)
      if (participant.id != group.youId &&
          participantIds.contains(participant.id))
        participant.name,
  ];
  if (names.length == 1) return names.single;
  final last = names.removeLast();
  return texts.namesWithLast(names.join(', '), last);
}
