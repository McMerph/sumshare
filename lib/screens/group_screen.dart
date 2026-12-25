import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'balances_view.dart';
import 'closes_with_escape.dart';
import 'new_expense_screen.dart';
import 'page_bar.dart';
import 'records_view.dart';
import 'saved_data.dart';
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
  var _isFormOpen = false;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final forms = _navigatorKey.currentState!;
    await forms.maybePop();
    if (mounted && !forms.canPop()) Navigator.of(context).pop();
  }

  Future<void> _addExpense() async {
    _messengerKey.currentState!.hideCurrentSnackBar();
    setState(() => _isFormOpen = true);
    await _navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => NewExpenseScreen(
          savedData: widget.savedData,
          groupId: widget.groupId,
        ),
      ),
    );
    if (mounted) setState(() => _isFormOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator(
      key: _navigatorKey,
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (context) => _GroupHome(
          savedData: widget.savedData,
          groupId: widget.groupId,
          tabs: _tabs,
          onLeave: _leave,
          onAddExpense: _addExpense,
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
      Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: SafeArea(
          minimum: paddingWithoutStatusBar,
          right: false,
          child: SizedBox(
            width: (MediaQuery.sizeOf(context).width * .4).clamp(200, 300),
            child: ListenableBuilder(
              listenable: widget.savedData,
              builder: (context, _) {
                final group = widget.savedData.groupWithId(widget.groupId);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageBar(
                      title: group.name,
                      leading: BackButton(onPressed: _leave),
                    ),
                    Expanded(child: RecordsView(group: group)),
                    if (group.participants.isNotEmpty)
                      _AddExpenseButton(
                        onPressed: _isFormOpen ? null : _addExpense,
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      const VerticalDivider(width: 1),
      Expanded(
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: true,
          child: child,
        ),
      ),
    ],
  );
}

bool _isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideWindowWidth;

class _GroupHome extends StatelessWidget {
  const _GroupHome({
    required this.savedData,
    required this.groupId,
    required this.tabs,
    required this.onLeave,
    required this.onAddExpense,
  });

  final SavedData savedData;
  final int groupId;
  final TabController tabs;
  final VoidCallback onLeave;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: savedData,
    builder: (context, _) {
      final texts = AppLocalizations.of(context);
      final group = savedData.groupWithId(groupId);
      final balances = BalancesView(group: group);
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
                    RecordsView(group: group),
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
    },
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
