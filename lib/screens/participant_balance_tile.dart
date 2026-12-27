import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/participant.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'amount_tile.dart';
import 'participant_dot.dart';
import 'shown_name.dart';

class ParticipantBalanceTile extends StatelessWidget {
  const ParticipantBalanceTile({
    super.key,
    required this.group,
    required this.participant,
    this.showsStart = false,
  });

  final Group group;
  final Participant participant;
  final bool showsStart;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final amounts = AmountFormat(group.currency);
    final details = [
      if (participant.id == group.youId) participant.name,
      if (showsStart && participant.startingBalance != 0)
        texts.startedAt(amounts.formatBalance(participant.startingBalance)),
    ];
    return AmountTile(
      padding: 16,
      leading: ParticipantDot(
        name: participant.name,
        position: group.participants.indexOf(participant),
      ),
      title: Text(
        shownName(participant, group: group, texts: texts),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: details.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final detail in details)
                  Text(detail, maxLines: 3, overflow: TextOverflow.ellipsis),
              ],
            ),
      amount: amounts.formatBalance(
        group.balanceByParticipantId[participant.id]!,
      ),
    );
  }
}
