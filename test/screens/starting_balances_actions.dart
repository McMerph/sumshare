import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/screens/starting_balance_row.dart';
import 'package:sumshare/screens/starting_debt_row.dart';

import 'expense_actions.dart';

Finder startingBalanceRow(String name) => find.byWidgetPredicate(
  (widget) => widget is StartingBalanceRow && widget.name == name,
);

Finder _inRow(String name, Finder matching) =>
    find.descendant(of: startingBalanceRow(name), matching: matching);

Finder balanceField(String name) => _inRow(name, find.byType(TextField));

Finder autoButton(String name) => _inRow(name, find.byType(ChoiceChip));

Finder directionField(String name) =>
    _inRow(name, find.byType(DropdownButtonFormField<bool>));

Future<void> chooseDirection(
  WidgetTester tester,
  String name,
  String direction,
) async {
  await tapOn(tester, directionField(name));
  await tester.tap(find.text(direction).last);
  await tester.pumpAndSettle();
}

void expectStartingBalances(Map<String, String> balanceByName) {
  for (final MapEntry(key: name, value: balance) in balanceByName.entries) {
    final amount = balance.split(' ').last;
    final direction = balance.replaceFirst(amount, '').trim();
    for (final text in [amount, if (direction.isNotEmpty) direction]) {
      expect(
        _inRow(name, find.text(text)),
        findsOne,
        reason: '$name should have $balance',
      );
    }
  }
}

void expectAuto(WidgetTester tester, String name) {
  final selected = tester
      .widgetList<StartingBalanceRow>(
        find.ancestor(
          of: find.byWidgetPredicate(
            (widget) => widget is ChoiceChip && widget.selected,
          ),
          matching: find.byType(StartingBalanceRow),
        ),
      )
      .map((row) => row.name);
  expect(selected, [name]);
}

Finder debt(int position) => find.byType(StartingDebtRow).at(position);

Finder debtAmount(int position) =>
    find.descendant(of: debt(position), matching: find.byType(TextField));

Finder _debtNames(int position) => find.descendant(
  of: debt(position),
  matching: find.byWidgetPredicate(
    (widget) => widget is DropdownButtonFormField,
  ),
);

Future<void> chooseInDebt(
  WidgetTester tester,
  int position, {
  String? from,
  String? to,
}) async {
  for (final (field, name) in [from, to].indexed) {
    if (name == null) continue;
    await tapOn(tester, _debtNames(position).at(field));
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }
}

void expectDebts(WidgetTester tester, List<String> debts) {
  expect(find.byType(StartingDebtRow), findsNWidgets(debts.length));
  for (final (position, expected) in debts.indexed) {
    final names = [
      for (final field in [0, 1])
        tester
            .widget<Text>(
              find.descendant(
                of: _debtNames(position).at(field),
                matching: find.byType(Text),
              ),
            )
            .data,
    ];
    expect(
      '${names.first} owes ${names.last} ${typed(tester, debtAmount(position))}',
      expected,
    );
  }
}
