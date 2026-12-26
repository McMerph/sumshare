import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/screens/large_amount_field.dart';
import 'package:sumshare/screens/participant_field.dart';

import 'expense_actions.dart';

Finder repaymentAmount() => find.descendant(
  of: find.byType(LargeAmountField),
  matching: find.byType(TextField),
);

Finder participantField(String label) => find.byWidgetPredicate(
  (widget) => widget is ParticipantField && widget.label == label,
);

Finder recordButtonFor(String suggestion) => find.descendant(
  of: find
      .ancestor(of: find.text(suggestion), matching: find.byType(Row))
      .first,
  matching: find.text('Record'),
);

Future<void> choose(WidgetTester tester, String label, String name) async {
  await tapOn(tester, participantField(label));
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

void expectRepayment({
  required String from,
  required String to,
  required String amount,
  required WidgetTester tester,
}) {
  for (final (label, name) in [('From', from), ('To', to)]) {
    expect(
      find
          .descendant(of: participantField(label), matching: find.text(name))
          .hitTestable(),
      findsOne,
      reason: '$label should be $name',
    );
  }
  expect(typed(tester, repaymentAmount()), amount);
}
