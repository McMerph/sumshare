import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'day_drag.dart';
import 'expense_tile.dart';
import 'shown_date.dart';

class RecordsView extends StatefulWidget {
  const RecordsView({
    super.key,
    required this.group,
    this.openExpenseId,
    required this.onOpen,
    required this.onMove,
  });

  final Group group;
  final int? openExpenseId;
  final ValueChanged<int> onOpen;
  final void Function(int expenseId, int toIndex) onMove;

  @override
  State<RecordsView> createState() => _RecordsViewState();
}

class _RecordsViewState extends State<RecordsView> {
  final _controller = DayDragController();
  // Global keys keep the focus on a tile while it moves in the list.
  final _tileKeyByExpenseId = <int, GlobalKey>{};
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The app can stay open past midnight, when "Today" becomes "Yesterday".
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _moveWithKeyboard(int expenseId, int toIndex) {
    widget.onMove(expenseId, toIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tile = _tileKeyByExpenseId[expenseId]!.currentContext;
      if (tile == null) return;
      for (final alignmentPolicy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(tile, alignmentPolicy: alignmentPolicy);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final group = widget.group;
    final amounts = AmountFormat(group.currency);
    final secondaryColor = Theme.of(context).colorScheme.onSurfaceVariant;
    if (group.expenses.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Text(
          texts.noExpenses,
          style: TextStyle(color: secondaryColor, fontSize: 16),
        ),
      );
    }
    final expensesByDate = group.expensesNewestFirst.groupListsBy(
      (expense) => expense.date,
    );
    // Without its own group, Tab would jump to expenses that are scrolled out of
    // view.
    return FocusTraversalGroup(
      child: CustomScrollView(
        controller: _controller,
        slivers: [
          for (final MapEntry(key: date, value: expenses)
              in expensesByDate.entries) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  header: true,
                  child: Text(
                    shownDate(date, texts),
                    style: TextStyle(color: secondaryColor),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              sliver: Builder(
                key: ValueKey(date),
                builder: (dayContext) => SliverReorderableList(
                  itemCount: expenses.length,
                  itemBuilder: (context, index) {
                    final expense = expenses[index];
                    return ExpenseTile(
                      key: _tileKeyByExpenseId.putIfAbsent(
                        expense.id,
                        GlobalKey.new,
                      ),
                      expense: expense,
                      group: group,
                      amounts: amounts,
                      isOpen: expense.id == widget.openExpenseId,
                      onTap: () => widget.onOpen(expense.id),
                      indexInDay: index,
                      countInDay: expenses.length,
                      onMove: (toIndex) =>
                          _moveWithKeyboard(expense.id, toIndex),
                      canStartDrag: () => _controller.draggedDay == null,
                    );
                  },
                  onReorderItem: (index, toIndex) =>
                      widget.onMove(expenses[index].id, toIndex),
                  proxyDecorator: (child, _, _) => DraggedTile(
                    controller: _controller,
                    dayContext: dayContext,
                    child: child,
                  ),
                ),
              ),
            ),
          ],
          const SliverPadding(padding: EdgeInsets.only(bottom: 16)),
        ],
      ),
    );
  }
}
