import 'package:material_ui/material_ui.dart';

import '../domain/equal_split.dart';
import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'shown_name.dart';

class LeftoverExplanation extends StatelessWidget {
  const LeftoverExplanation({
    super.key,
    required this.group,
    required this.total,
    required this.split,
    required this.amounts,
  });

  final Group group;
  final int total;
  final EqualSplit split;
  final AmountFormat amounts;

  String _whoTakesIt(AppLocalizations texts) {
    final takesLeftoverIds = split.takesLeftoverIds;
    final shownTotal = amounts.format(total);
    final count = split.shareByParticipantId.length;
    final extra = amounts.format(1);
    if (takesLeftoverIds.length == 1 &&
        takesLeftoverIds.single == group.youId) {
      return texts.youTakeExtra(shownTotal, count, extra);
    }
    final names = shownNames(
      takesLeftoverIds,
      group: group,
      texts: texts,
      textForYou: texts.youInSentence,
    );
    return takesLeftoverIds.length == 1
        ? texts.oneTakesExtra(shownTotal, count, names, extra)
        : texts.severalTakeExtra(shownTotal, count, names, extra);
  }

  String _whoIsNext(AppLocalizations texts) {
    final next = group.participants.firstWhere(
      (participant) => participant.id == split.nextForLeftoverId,
    );
    return next.id == group.youId
        ? texts.youAreNextForExtra
        : texts.oneIsNextForExtra(next.name);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: Text('${_whoTakesIt(texts)} ${_whoIsNext(texts)}'),
    );
  }
}
