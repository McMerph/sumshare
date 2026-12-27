import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/group_record.dart';
import '../domain/suggested_repayments.dart';
import '../l10n/app_localizations.dart';
import 'balances_view.dart';
import 'closes_with_escape.dart';
import 'expense_screen.dart';
import 'group_settings_screen.dart';
import 'page_bar.dart';
import 'records_view.dart';
import 'repayment_screen.dart';
import 'saved_data.dart';
import 'show_message.dart';
import 'theme.dart';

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
  late var _lastKnownGroup = widget.savedData.groupWithId(widget.groupId);
  Widget? _form;
  int? _openRecordId;

  // After deletion, this page still shows the group while it slides away.
  Group get _group => _lastKnownGroup =
      widget.savedData.groupOrNullWithId(widget.groupId) ?? _lastKnownGroup;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (await _closeForm() && mounted) Navigator.of(context).pop();
  }

  Future<bool> _closeForm() async {
    final forms = _navigatorKey.currentState!;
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
      ),
    );
  }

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
          listenable: widget.savedData,
          builder: (context, _) => _GroupHome(
            group: _group,
            tabs: _tabs,
            onLeave: _leave,
            onAddExpense: _addExpense,
            onOpenRecord: _openRecord,
            onRecordRepayment: _recordRepayment,
            onMoveRecord: _moveRecord,
            onOpenSettings: _openSettings,
            onAddParticipants: () => _openSettings(addsParticipant: true),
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
                        trailing: _SettingsButton(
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
                          onMove: _moveRecord,
                        ),
                      ),
                      if (group.participants.isNotEmpty)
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

bool _isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideWindowWidth;

class _GroupHome extends StatelessWidget {
  const _GroupHome({
    required this.group,
    required this.tabs,
    required this.onLeave,
    required this.onAddExpense,
    required this.onOpenRecord,
    required this.onRecordRepayment,
    required this.onMoveRecord,
    required this.onOpenSettings,
    required this.onAddParticipants,
  });

  final Group group;
  final TabController tabs;
  final VoidCallback onLeave;
  final VoidCallback onAddExpense;
  final ValueChanged<GroupRecord> onOpenRecord;
  final ValueChanged<SuggestedRepayment?> onRecordRepayment;
  final void Function(int recordId, int toIndex) onMoveRecord;
  final VoidCallback onOpenSettings;
  final VoidCallback onAddParticipants;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final balances = BalancesView(
      group: group,
      onRecordRepayment: onRecordRepayment,
      onAddParticipants: onAddParticipants,
    );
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
              trailing: _SettingsButton(onPressed: onOpenSettings),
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
                    onMove: onMoveRecord,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: group.participants.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: _AddExpenseButton(onPressed: onAddExpense),
            ),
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
