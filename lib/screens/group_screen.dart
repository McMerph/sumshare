import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/group_record.dart';
import '../domain/suggested_repayments.dart';
import '../l10n/app_localizations.dart';
import 'archived_balances_view.dart';
import 'ask_to_discard.dart';
import 'balances_view.dart';
import 'closes_with_escape.dart';
import 'expense_screen.dart';
import 'group_settings_screen.dart';
import 'new_group_screen.dart';
import 'page_bar.dart';
import 'records_view.dart';
import 'repayment_screen.dart';
import 'saved_data.dart';
import 'show_message.dart';
import 'theme.dart';
import 'typed_archive_note.dart';

class GroupScreen extends StatefulWidget {
  const GroupScreen({
    super.key,
    required this.savedData,
    required this.groupId,
  });

  final SavedData savedData;
  final int groupId;

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen>
    with SingleTickerProviderStateMixin {
  // Without this key, everything typed in an open form would be lost when the
  // layout changes between narrow and wide, such as when a phone is turned.
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final _tabs = TabController(length: 2, vsync: this);
  final _archiveNote = TypedArchiveNote();
  late var _lastKnownGroup = widget.savedData.groupWithId(widget.groupId);
  Widget? _form;
  int? _openRecordId;

  // After deletion, this page still shows the group while it slides away.
  Group get _group => _lastKnownGroup =
      widget.savedData.groupOrNullWithId(widget.groupId) ?? _lastKnownGroup;

  @override
  void dispose() {
    _tabs.dispose();
    _archiveNote.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (!await _closeForm() || !mounted) return;
    if (_archiveNote.hasChanges) {
      final discards = await askToDiscard(
        context,
        question: AppLocalizations.of(context).discardChanges,
      );
      if (!discards || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  Future<bool> _closeForm() async {
    final forms = _navigatorKey.currentState!;
    if (!forms.canPop()) return true;
    await forms.maybePop();
    return mounted && !forms.canPop();
  }

  Future<void> _addExpense() => _openForm(
    ExpenseScreen(savedData: widget.savedData, groupId: widget.groupId),
  );

  Future<void> _recordRepayment(SuggestedRepayment? suggestion) => _openForm(
    RepaymentScreen(
      savedData: widget.savedData,
      groupId: widget.groupId,
      suggestion: suggestion,
    ),
  );

  Future<void> _openSettings({bool addsParticipant = false}) async {
    if (!await _closeForm()) return;
    await _openForm(
      GroupSettingsScreen(
        savedData: widget.savedData,
        groupId: widget.groupId,
        addsParticipant: addsParticipant,
        onDeleted: _leaveDeletedGroup,
        onContinue: _continueWithout,
      ),
    );
  }

  void _continueWithout(int participantId, {required String archiveNote}) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => NewGroupScreen(
            savedData: widget.savedData,
            continued: (
              oldGroupId: widget.groupId,
              withoutId: participantId,
              archiveNote: archiveNote,
            ),
          ),
        ),
      );

  void _leaveDeletedGroup() {
    showMessage(
      ScaffoldMessenger.of(context),
      AppLocalizations.of(context).groupDeleted,
    );
    Navigator.of(context).pop();
  }

  Future<void> _openRecord(GroupRecord record) async {
    if (_openRecordId == record.id) return;
    if (!await _closeForm()) return;
    await _openForm(switch (record) {
      Expense() => ExpenseScreen(
        savedData: widget.savedData,
        groupId: widget.groupId,
        expenseId: record.id,
      ),
      Repayment() => RepaymentScreen(
        savedData: widget.savedData,
        groupId: widget.groupId,
        repaymentId: record.id,
      ),
    }, recordId: record.id);
  }

  Future<void> _openForm(Widget form, {int? recordId}) async {
    _messengerKey.currentState!.hideCurrentSnackBar();
    setState(() {
      _form = form;
      _openRecordId = recordId;
    });
    await _navigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (context) => form),
    );
    if (!mounted || _form != form) return;
    setState(() {
      _form = null;
      _openRecordId = null;
    });
  }

  Future<void> _moveRecord(int recordId, int toIndex) async {
    final texts = AppLocalizations.of(context);
    try {
      await widget.savedData.moveRecord(
        widget.groupId,
        recordId,
        toIndex: toIndex,
      );
    } on Exception {
      if (!mounted) return;
      showMessage(_messengerKey.currentState!, texts.orderNotSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator(
      key: _navigatorKey,
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (context) => ListenableBuilder(
          listenable: Listenable.merge([widget.savedData, _archiveNote]),
          builder: (context, _) => PopScope(
            canPop: !_archiveNote.hasChanges,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _leave();
            },
            child: _home(_group),
          ),
        ),
      ),
    );
    return ScaffoldMessenger(
      key: _messengerKey,
      child: NavigatorPopHandler<Object?>(
        onPopWithResult: (_) => _navigatorKey.currentState!.maybePop(),
        child: ClosesWithEscape(
          child: _isWide(context) ? _besideRecords(navigator) : navigator,
        ),
      ),
    );
  }

  Widget _home(Group group) => _GroupHome(
    group: group,
    balances: group.isArchived
        ? ArchivedBalancesView(
            savedData: widget.savedData,
            group: group,
            typedNote: _archiveNote,
            onDeleted: _leaveDeletedGroup,
          )
        : BalancesView(
            group: group,
            onRecordRepayment: _recordRepayment,
            onAddParticipants: () => _openSettings(addsParticipant: true),
          ),
    tabs: _tabs,
    onLeave: _leave,
    onAddExpense: _addExpense,
    onOpenRecord: _openRecord,
    onMoveRecord: _moveRecord,
    onOpenSettings: _openSettings,
  );

  Widget _besideRecords(Widget child) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FocusTraversalGroup(
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: SafeArea(
            minimum: paddingWithoutStatusBar,
            right: false,
            child: SizedBox(
              width: (MediaQuery.sizeOf(context).width * .4).clamp(200, 300),
              child: ListenableBuilder(
                listenable: widget.savedData,
                builder: (context, _) {
                  final group = _group;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PageBar(
                        title: group.name,
                        leading: BackButton(onPressed: _leave),
                        trailing: group.isArchived
                            ? null
                            : _SettingsButton(
                                onPressed: _form is GroupSettingsScreen
                                    ? null
                                    : _openSettings,
                              ),
                      ),
                      Expanded(
                        child: RecordsView(
                          group: group,
                          openRecordId: _openRecordId,
                          onOpen: _openRecord,
                          onMove: group.isArchived ? null : _moveRecord,
                        ),
                      ),
                      if (_canAddExpenses(group))
                        _AddExpenseButton(
                          onPressed: _form == null ? _addExpense : null,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
      const VerticalDivider(width: 1),
      Expanded(
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: true,
          // Without its own container, the page here would hide the records
          // from screen readers.
          child: Semantics(container: true, child: child),
        ),
      ),
    ],
  );
}

bool _canAddExpenses(Group group) =>
    !group.isArchived && group.participants.isNotEmpty;

bool _isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideWindowWidth;

class _GroupHome extends StatelessWidget {
  const _GroupHome({
    required this.group,
    required this.balances,
    required this.tabs,
    required this.onLeave,
    required this.onAddExpense,
    required this.onOpenRecord,
    required this.onMoveRecord,
    required this.onOpenSettings,
  });

  final Group group;
  final Widget balances;
  final TabController tabs;
  final VoidCallback onLeave;
  final VoidCallback onAddExpense;
  final ValueChanged<GroupRecord> onOpenRecord;
  final void Function(int recordId, int toIndex) onMoveRecord;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    if (_isWide(context)) {
      return Scaffold(
        body: SafeArea(
          minimum: paddingWithoutStatusBar,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: contentWidth),
              child: balances,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        minimum: paddingWithoutStatusBar,
        child: Column(
          children: [
            PageBar(
              title: group.name,
              leading: BackButton(onPressed: onLeave),
              trailing: group.isArchived
                  ? null
                  : _SettingsButton(onPressed: onOpenSettings),
            ),
            TabBar(
              controller: tabs,
              tabs: [
                Tab(text: texts.balances),
                Tab(text: texts.records),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: tabs,
                children: [
                  balances,
                  RecordsView(
                    group: group,
                    onOpen: onOpenRecord,
                    onMove: group.isArchived ? null : onMoveRecord,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _canAddExpenses(group)
          ? SafeArea(
              top: false,
              child: _AddExpenseButton(onPressed: onAddExpense),
            )
          : null,
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: AppLocalizations.of(context).groupSettings,
    icon: const Icon(Icons.settings_outlined),
  );
}

class _AddExpenseButton extends StatelessWidget {
  const _AddExpenseButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
      child: Text(AppLocalizations.of(context).addExpense),
    ),
  );
}
