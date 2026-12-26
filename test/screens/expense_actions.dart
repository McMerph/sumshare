import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/domain/group_currency.dart';
import 'package:sumshare/screens/large_amount.dart';
import 'package:sumshare/screens/records_view.dart';

import 'screen_actions.dart';

Group friends({GroupCurrency currency = (code: 'USD', decimalPlaces: 2)}) =>
    Group.create(id: 1, name: 'Road trip', currency: currency)
        .addParticipant('Alex')
        .addParticipant('Sam')
        .addParticipant('Jo')
        .chooseYou(1);

Finder recordTile(String title) => find.descendant(
  of: find.byType(RecordsView),
  matching: find.widgetWithText(ListTile, title),
);

Finder sharedByRow(String name) => find.widgetWithText(CheckboxListTile, name);

Future<void> tapOn(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder total(String amount) =>
    find.descendant(of: find.byType(LargeAmount), matching: find.text(amount));
Finder titleField() => find.widgetWithText(TextField, 'What was it for?');
Finder noteField() => find.widgetWithText(TextField, 'Note');
Finder paidField(String name) => find.descendant(
  of: find.ancestor(of: find.text(name), matching: find.byType(Row)).first,
  matching: find.byType(TextField),
);

Future<void> enter(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

String typed(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field).controller!.text;

Future<void> addExpense(
  WidgetTester tester,
  String title,
  String amount, {
  String paidBy = 'You',
  List<String> without = const [],
  String note = '',
}) async {
  await tap(tester, 'Add expense');
  await enter(tester, paidField(paidBy), amount);
  await enter(tester, titleField(), title);
  await enter(tester, noteField(), note);
  for (final name in without) {
    await tapOn(tester, sharedByRow(name));
  }
  await tap(tester, 'Save');
}

void expectBalances(Map<String, String> balanceByName) {
  for (final MapEntry(key: name, value: balance) in balanceByName.entries) {
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, name),
        matching: find.text(balance),
      ),
      findsOne,
      reason: '$name should have $balance',
    );
  }
}

void expectShares(Map<String, String?> shareByName) {
  for (final MapEntry(key: name, value: share) in shareByName.entries) {
    expect(
      find.descendant(
        of: sharedByRow(name),
        matching: find.textContaining(RegExp(r'\d')),
      ),
      share == null ? findsNothing : findsOne,
      reason: '$name should have ${share ?? 'no share'}',
    );
    if (share != null) {
      expect(
        find.descendant(of: sharedByRow(name), matching: find.text(share)),
        findsOne,
        reason: '$name should have $share',
      );
    }
  }
}

void expectAbove(WidgetTester tester, String upper, String lower) => expect(
  tester.getTopLeft(find.text(upper)).dy,
  lessThan(tester.getTopLeft(find.text(lower)).dy),
  reason: '$upper should be above $lower',
);
