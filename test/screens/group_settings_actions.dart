import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/screens/conversion_rate_field.dart';
import 'package:sumshare/screens/currency_field.dart';
import 'package:sumshare/screens/typed_participant_list.dart';

import 'expense_actions.dart';

const nameRepeated = 'Someone else has this name. Change one of them.';
const cannotBeRemoved =
    'This person has expenses, repayments, or a starting balance, so they '
    'can’t be removed.';
const saveChangesFirst = 'Save your changes first.';

Future<void> openGroupSettings(WidgetTester tester) =>
    tapOn(tester, find.byTooltip('Group settings'));

Finder groupNameField() => find.byType(TextField).first;

Finder nameField(int position) => find
    .descendant(
      of: find.byType(TypedParticipantList),
      matching: find.byType(TextField),
    )
    .at(position);

Finder currencyField() => find.byType(CurrencyField);

Finder rateField() => find.descendant(
  of: find.byType(ConversionRateField),
  matching: find.byType(TextField),
);

Future<void> chooseCurrency(
  WidgetTester tester, {
  required String searched,
  required String name,
}) async {
  await tapOn(tester, currencyField());
  await enter(tester, find.byType(TextField).last, searched);
  await tapOn(tester, find.text(name));
}

Finder youButton(int position) => find
    .descendant(
      of: find.byType(TypedParticipantList),
      matching: find.byType(ChoiceChip),
    )
    .at(position);

void expectYou(WidgetTester tester, List<bool> isYouByPosition) => expect(
  tester
      .widgetList<ChoiceChip>(
        find.descendant(
          of: find.byType(TypedParticipantList),
          matching: find.byType(ChoiceChip),
        ),
      )
      .map((button) => button.selected),
  isYouByPosition,
);
