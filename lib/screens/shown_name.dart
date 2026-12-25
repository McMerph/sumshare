import '../domain/group.dart';
import '../domain/participant.dart';
import '../l10n/app_localizations.dart';

String shownName(
  Participant participant, {
  required Group group,
  required AppLocalizations texts,
}) => participant.id == group.youId ? texts.you : participant.name;
