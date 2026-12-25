import 'package:material_ui/material_ui.dart';

import '../domain/expense.dart';
import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'amount_tile.dart';
import 'keyboard_list.dart';
import 'shown_date.dart';
import 'shown_name.dart';

class RecordsView extends StatefulWidget {
  const RecordsView({super.key, required this.group});

  final Group group;

  @override
  State<RecordsView> createState() => _RecordsViewState();
}

class _RecordsViewState extends State<RecordsView> {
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
    super.dispose();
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
    final expenses = group.expensesNewestFirst;
    return KeyboardList(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
      children: [
        for (final (index, expense) in expenses.indexed) ...[
          if (index == 0 || expenses[index - 1].date != expense.date)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 2),
              child: Semantics(
                header: true,
                child: Text(
                  shownDate(expense.date, texts),
                  style: TextStyle(color: secondaryColor),
                ),
              ),
            ),
          _ExpenseTile(expense: expense, group: group, amounts: amounts),
        ],
      ],
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({
    required this.expense,
    required this.group,
    required this.amounts,
  });

  final Expense expense;
  final Group group;
  final AmountFormat amounts;

  String _payers(AppLocalizations texts) {
    final payerIds = [
      for (final contribution in expense.contributions) contribution.payerId,
    ];
    final names = shownNames(
      payerIds,
      group: group,
      texts: texts,
      textForYou: texts.youAmongPayers,
    );
    if (payerIds.length > 1) return texts.severalPaid(names);
    return payerIds.single == group.youId
        ? texts.youPaid
        : texts.onePaid(names);
  }

  @override
  Widget build(BuildContext context) => AmountTile(
    title: Text(expense.title, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _payers(AppLocalizations.of(context)),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (expense.note.isNotEmpty) Text(expense.note),
      ],
    ),
    amount: amounts.format(expense.total),
  );
}
