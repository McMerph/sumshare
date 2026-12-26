import 'package:material_ui/material_ui.dart';

import '../domain/equal_split.dart';
import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'amount_text.dart';
import 'participant_dot.dart';
import 'shown_name.dart';

class SharedByList extends StatelessWidget {
  const SharedByList({
    super.key,
    required this.group,
    required this.total,
    required this.split,
    required this.amounts,
    required this.onTap,
  });

  final Group group;
  final int total;
  final EqualSplit? split;
  final AmountFormat amounts;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (position, participant) in group.participants.indexed)
          _SharedByRow(
            name: shownName(participant, group: group, texts: texts),
            dot: ParticipantDot(
              name: participant.name,
              position: position,
              isColored: _shares(participant.id),
            ),
            isSelected: _shares(participant.id),
            share: total > 0 && _shares(participant.id)
                ? amounts.format(split!.shareByParticipantId[participant.id]!)
                : null,
            onTap: () => onTap(participant.id),
          ),
      ],
    );
  }

  bool _shares(int participantId) =>
      split?.shareByParticipantId.containsKey(participantId) ?? false;
}

class _SharedByRow extends StatelessWidget {
  const _SharedByRow({
    required this.name,
    required this.dot,
    required this.isSelected,
    required this.share,
    required this.onTap,
  });

  final String name;
  final Widget dot;
  final bool isSelected;
  final String? share;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => CheckboxTheme(
        data: const CheckboxThemeData(
          visualDensity: VisualDensity(
            horizontal: VisualDensity.minimumDensity,
            vertical: VisualDensity.minimumDensity,
          ),
        ),
        child: CheckboxListTile(
          value: isSelected,
          onChanged: (_) => onTap(),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          horizontalTitleGap: 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Row(
            spacing: 10,
            children: [
              dot,
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected ? null : colors.onSurfaceVariant,
                    fontSize: 16,
                  ),
                ),
              ),
              if (share case final share?)
                AmountText(share, maxWidth: constraints.maxWidth * .4),
            ],
          ),
        ),
      ),
    );
  }
}
