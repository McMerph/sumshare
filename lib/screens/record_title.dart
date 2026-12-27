import '../domain/group.dart';
import '../domain/group_record.dart';
import '../l10n/app_localizations.dart';

String recordTitle(
  GroupRecord record, {
  required Group group,
  required AppLocalizations texts,
}) {
  switch (record) {
    case Expense(:final title):
      return title;
    case Repayment(:final fromId, :final toId):
      final from = group.participantWithId(fromId).name;
      final to = group.participantWithId(toId).name;
      if (fromId == group.youId) return texts.youRepaidOne(to);
      if (toId == group.youId) return texts.oneRepaidYou(from);
      return texts.oneRepaidOne(from, to);
  }
}
