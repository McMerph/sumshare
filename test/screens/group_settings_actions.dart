import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/screens/currency_field.dart';
import 'package:sumshare/screens/typed_participant_list.dart';

import 'expense_actions.dart';

const nameRepeated = 'Someone else has this name. Change one of them.';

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

Finder youButton(int position) => find
    .descendant(
      of: find.byType(TypedParticipantList),
      matching: find.byType(ChoiceChip),
    )
    .at(position);

void expectYou(WidgetTester tester, List<bool> isYouByPosition) => expect(
  tester
      .widgetList<ChoiceChip>(find.byType(ChoiceChip))
      .map((button) => button.selected),
  isYouByPosition,
);
