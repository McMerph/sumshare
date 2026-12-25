import 'package:material_ui/material_ui.dart';

import '../currencies/find_currency.dart';
import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'closes_with_escape.dart';
import 'page_bar.dart';
import 'participant_dot.dart';
import 'saved_data.dart';
import 'shown_name.dart';
import 'theme.dart';

class GroupScreen extends StatelessWidget {
  const GroupScreen({
    super.key,
    required this.savedData,
    required this.groupId,
  });

  final SavedData savedData;
  final int groupId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: savedData,
    builder: (context, _) {
      final group = savedData.groupWithId(groupId);
      final width = MediaQuery.sizeOf(context).width;
      final bar = PageBar(title: group.name, leading: const BackButton());
      if (width < wideWindowWidth) {
        return ClosesWithEscape(
          child: Scaffold(
            body: SafeArea(
              minimum: paddingWithoutStatusBar,
              child: Column(
                children: [
                  bar,
                  Expanded(child: _GroupDetails(group: group)),
                ],
              ),
            ),
          ),
        );
      }
      return ClosesWithEscape(
        child: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: SafeArea(
                  minimum: paddingWithoutStatusBar,
                  right: false,
                  child: SizedBox(
                    width: (width * .4).clamp(200, 300),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [bar, const _NoRecords()],
                    ),
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: SafeArea(
                  minimum: paddingWithoutStatusBar,
                  left: false,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: contentWidth),
                      child: _GroupDetails(group: group),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _NoRecords extends StatelessWidget {
  const _NoRecords();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      AppLocalizations.of(context).noExpenses,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 16,
      ),
    ),
  );
}

class _GroupDetails extends StatelessWidget {
  const _GroupDetails({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final currency = currencyWithCode(group.currency.code);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        ListTile(
          title: Text(
            currency?.nameIn(texts.localeName) ??
                group.currency.code ??
                texts.noCurrency,
          ),
          subtitle: Text(texts.currency),
          trailing: currency == null ? null : Text(currency.symbolAndCode),
        ),
        const Divider(indent: 16, endIndent: 16),
        if (group.participants.isEmpty)
          ListTile(title: Text(texts.noParticipants)),
        for (final (position, participant) in group.participants.indexed)
          ListTile(
            leading: ParticipantDot(name: participant.name, position: position),
            title: Text(shownName(participant, group: group, texts: texts)),
            subtitle: participant.id == group.youId
                ? Text(participant.name)
                : null,
          ),
      ],
    );
  }
}
