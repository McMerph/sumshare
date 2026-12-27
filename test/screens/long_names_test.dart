import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/screens/balances_view.dart';
import 'package:sumshare/screens/records_view.dart';

import 'expense_actions.dart';
import 'group_settings_actions.dart';
import 'memory_storage.dart';
import 'repayment_actions.dart';
import 'screen_actions.dart';

const windowSizes = {
  'a small phone': Size(320, 568),
  'a phone on its side': Size(874, 402),
  'an unfolded phone': Size(673, 841),
  'a desktop window': Size(1920, 1080),
};

final longNames = {
  'many words': 'Alexandra Constantinople-Montgomery and all her friends ' * 3,
  'one long word': 'W' * 120,
  'emoji': '👨‍👩‍👧‍👦' * 60,
};

Future<void> scrollTo(WidgetTester tester, Type view, String text) =>
    tester.scrollUntilVisible(
      find.descendant(of: find.byType(view), matching: find.text(text)),
      100,
      scrollable: find
          .descendant(of: find.byType(view), matching: find.byType(Scrollable))
          .first,
    );

void main() {
  for (final MapEntry(key: window, value: size) in windowSizes.entries) {
    for (final MapEntry(key: kind, value: name) in longNames.entries) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('$kind in a name fits $window with text size $textScale', (
          tester,
        ) async {
          final longName = name.trim();
          final storage = MemoryStorage();
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          await resize(tester, size);
          await openAppWith(tester, storage);
          await tester.tap(find.byTooltip('App settings'));
          await tester.pumpAndSettle();

          expect(find.text('Same as device').hitTestable(), findsOne);
          expect(find.byType(BackButton).hitTestable(), findsOne);

          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tap(tester, 'New group');
          await tap(tester, 'US Dollar');
          await tester.enterText(find.byType(TextField).last, longName);
          await tester.pumpAndSettle();

          expect(find.textContaining('Use “').hitTestable(), findsOne);

          await tester.tap(find.textContaining('Use “'));
          await tester.pumpAndSettle();
          await type(tester, 0, longName);
          await type(tester, 1, longName);
          await type(tester, 2, longName);
          await tap(tester, 'Create');

          expect(find.text(nameRepeated), findsOne);

          await type(tester, 2, '$longName 2');
          await tap(tester, 'Create');

          expect(find.byType(BackButton).hitTestable(), findsOne);

          await openGroupSettings(tester);

          expect(find.text('Save').hitTestable(), findsOne);
          expect(find.byType(CloseButton).hitTestable(), findsOne);

          await enter(tester, nameField(1), longName);
          await tap(tester, 'Save');
          await tester.ensureVisible(find.text(nameRepeated));

          expect(find.text(nameRepeated).hitTestable(), findsOne);

          await enter(tester, nameField(1), '$longName 2');
          await tapOn(tester, youButton(1));

          expectYou(tester, [false, true]);
          expect(youButton(1).hitTestable(), findsOne);
          expect(tester.getSize(nameField(1)).width, greaterThan(100));

          await tapOn(tester, youButton(0));
          await tester.tap(find.byType(CloseButton));
          await tester.pumpAndSettle();

          expect(find.byTooltip('Group settings').hitTestable(), findsOne);

          await scrollTo(tester, BalancesView, '$longName 2');

          expect(find.text('$longName 2'), findsOne);

          await tap(tester, 'Add expense');
          await tester.enterText(find.byType(TextField).first, '999999999999');
          await tester.enterText(find.byType(TextField).at(1), '999999999998');
          await tester.enterText(titleField(), longName);
          await tester.enterText(noteField(), 'Note $longName');
          await tester.pumpAndSettle();

          expect(find.text('Save').hitTestable(), findsOne);
          expect(find.byType(CloseButton).hitTestable(), findsOne);

          final lastRow = find.widgetWithText(CheckboxListTile, '$longName 2');
          await tester.scrollUntilVisible(
            lastRow,
            100,
            scrollable: find
                .ancestor(
                  of: find.text('Shared by'),
                  matching: find.byType(Scrollable),
                )
                .first,
          );

          expect(lastRow.hitTestable(), findsOne);
          expect(find.textContaining('between 2 people'), findsOne);

          await tap(tester, 'Save');

          expect(find.text('Add expense').hitTestable(), findsOne);

          await tap(tester, 'Add expense');
          await tester.enterText(find.byType(TextField).first, '999999999999');
          await tester.enterText(titleField(), 'Taxi');
          await tap(tester, 'Save');

          final recordSuggestion = find.widgetWithText(FilledButton, 'Record');
          await tester.scrollUntilVisible(
            recordSuggestion,
            100,
            scrollable: find
                .descendant(
                  of: find.byType(BalancesView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tapOn(tester, recordSuggestion);

          expect(find.text('Save').hitTestable(), findsOne);
          expect(find.byType(CloseButton).hitTestable(), findsOne);

          await tester.enterText(repaymentAmount(), '999999999999');
          await tester.pumpAndSettle();
          await tapOn(tester, participantField('From'));

          expect(find.text('$longName 2').hitTestable(), findsWidgets);

          await press(tester, LogicalKeyboardKey.escape);
          await tapOn(tester, find.byTooltip('Switch From and To'));
          await tester.enterText(noteField(), 'Cash');
          await tap(tester, 'Save');

          expect(find.text('Change amount').hitTestable(), findsOne);

          final recordAnyway = find.textContaining('999,999,999,999').last;

          expect(recordAnyway.hitTestable(), findsOne);

          await tapOn(tester, recordAnyway);

          expect(find.text('Add expense').hitTestable(), findsOne);

          if (size.width < 600) await tap(tester, 'Records');

          expect(find.text('Today'), findsOne);

          await scrollTo(tester, RecordsView, longName);
          await tapOn(
            tester,
            find.descendant(
              of: find.byType(RecordsView),
              matching: find.text(longName),
            ),
          );

          expect(find.text('Save').hitTestable(), findsOne);
          expect(find.byType(CloseButton).hitTestable(), findsOne);

          await tap(tester, 'Delete expense');

          expect(find.text('Cancel').hitTestable(), findsOne);
          expect(find.text('Delete').hitTestable(), findsOne);

          await tap(tester, 'Cancel');
          await tester.tap(find.byType(CloseButton));
          await tester.pumpAndSettle();

          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();

          expect(find.text(longName).hitTestable(), findsOne);
          expect(find.text('New group').hitTestable(), findsOne);
          expect(find.byTooltip('App settings').hitTestable(), findsOne);

          await tap(tester, longName);
          await openGroupSettings(tester);
          await chooseCurrency(
            tester,
            searched: 'M' * 10,
            name: 'Use “${'M' * 10}”',
          );
          await enter(tester, rateField(), '0.999999');

          expect(rateField().hitTestable(), findsOne);
          expect(tester.getSize(rateField()).width, greaterThan(100));
          expect(find.byTooltip('Swap the currencies').hitTestable(), findsOne);

          await tester.ensureVisible(find.textContaining('→').last);
          await tester.pumpAndSettle();

          expect(find.textContaining('→').last.hitTestable(), findsOne);

          await tap(tester, 'Save');

          expect(find.text('Cancel').hitTestable(), findsOne);
          expect(find.text('Convert').hitTestable(), findsOne);

          await tap(tester, 'Convert');

          expect(find.byTooltip('Group settings').hitTestable(), findsOne);

          await openGroupSettings(tester);
          await tap(tester, 'Delete group');

          expect(find.text('Cancel').hitTestable(), findsOne);
          expect(find.text('Delete').hitTestable(), findsOne);

          await tap(tester, 'Delete');

          expect(find.text('New group').hitTestable(), findsOne);
          expect(storage.groups, isEmpty);
        });
      }
    }
  }
}
