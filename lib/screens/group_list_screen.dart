import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'amount_tile.dart';
import 'column_page.dart';
import 'group_screen.dart';
import 'new_group_screen.dart';
import 'page_bar.dart';
import 'problem_text.dart';
import 'saved_data.dart';
import 'section_heading.dart';
import 'settings_screen.dart';
import 'shown_name.dart';
import 'theme.dart';

const appName = 'SumShare';

class GroupListScreen extends StatelessWidget {
  const GroupListScreen({super.key, required this.savedData});

  final SavedData savedData;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: savedData,
    builder: (context, _) {
      if (savedData.state == LoadingState.loading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final texts = AppLocalizations.of(context);
      final (active, archived) = (
        savedData.groups.whereNot((group) => group.isArchived),
        savedData.groups.where((group) => group.isArchived),
      );
      Widget tile(Group group) =>
          _GroupTile(group: group, onTap: () => _openGroup(context, group.id));
      return Scaffold(
        body: SafeArea(
          minimum: paddingWithoutStatusBar,
          child: ColumnPage(
            title: appName,
            actions: [
              if (savedData.state == LoadingState.loaded)
                IconButton(
                  onPressed: () => _openSettings(context),
                  tooltip: texts.appSettings,
                  icon: const Icon(Icons.settings_outlined),
                ),
            ],
            child: switch (savedData.state) {
              LoadingState.updateNeeded => _NotOpened(
                problem: texts.updateNeeded,
              ),
              LoadingState.failed => _NotOpened(
                problem: texts.groupsNotOpened,
                onTryAgain: savedData.load,
              ),
              LoadingState.loading || LoadingState.loaded => Column(
                children: [
                  PageBar(
                    title: texts.groups,
                    titleStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 16,
                    ),
                    actions: [
                      FilledButton(
                        onPressed: () => _startGroup(context),
                        child: Text(texts.newGroup),
                      ),
                    ],
                  ),
                  Expanded(
                    child: savedData.groups.isEmpty
                        ? const _NoGroups()
                        : ListView(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            children: [
                              ...active.map(tile),
                              if (archived.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    24,
                                    8,
                                    4,
                                  ),
                                  child: SectionHeading(title: texts.archived),
                                ),
                              ...archived.map(tile),
                            ],
                          ),
                  ),
                ],
              ),
            },
          ),
        ),
      );
    },
  );

  void _openSettings(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => SettingsScreen(savedData: savedData),
    ),
  );

  void _startGroup(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => NewGroupScreen(savedData: savedData),
    ),
  );

  void _openGroup(BuildContext context, int groupId) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) =>
              GroupScreen(savedData: savedData, groupId: groupId),
        ),
      );
}

class _NoGroups extends StatelessWidget {
  const _NoGroups();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    child: Text(
      AppLocalizations.of(context).noGroups,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 16,
        height: 1.5,
      ),
    ),
  );
}

class _NotOpened extends StatelessWidget {
  const _NotOpened({required this.problem, this.onTryAgain});

  final String problem;
  final VoidCallback? onTryAgain;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          ProblemText(problem),
          if (onTryAgain != null)
            FilledButton(onPressed: onTryAgain, child: Text(texts.tryAgain)),
        ],
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group, required this.onTap});

  final Group group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final names = [
      for (final participant in group.participants)
        shownName(participant, group: group, texts: texts),
    ];
    final yourBalance = group.isArchived
        ? null
        : group.balanceByParticipantId[group.youId];
    return AmountTile(
      title: Text(
        group.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: group.isArchived
              ? Theme.of(context).colorScheme.onSurfaceVariant
              : null,
        ),
      ),
      subtitle: Text(
        names.isEmpty ? texts.noParticipants : names.join(', '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      amount: switch (yourBalance) {
        null => null,
        0 => texts.settled,
        final balance => AmountFormat(group.currency).formatBalance(balance),
      },
      onTap: onTap,
    );
  }
}
