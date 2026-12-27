import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/domain/group_record.dart';
import 'package:sumshare/screens/conversion_examples.dart';

import 'expense_actions.dart';
import 'group_settings_actions.dart';
import 'memory_storage.dart';
import 'screen_actions.dart';

Group roadTrip() => friends().addExpense(
  title: 'Hotel',
  date: CalendarDate(2026, 12, 25),
  contributions: const [Contribution(payerId: 1, amount: 9000)],
  sharedByIds: {1, 2, 3},
);

void main() {
  late MemoryStorage storage;

  setUp(() => storage = MemoryStorage());

  Group saved() => storage.groups.single;

  Iterable<String> savedNames() =>
      saved().participants.map((participant) => participant.name);

  Future<void> openGroup(WidgetTester tester, Group group) async {
    storage.groups = [group];
    await openAppWith(tester, storage);
    await tap(tester, group.name);
  }

  Future<void> openSettingsOf(WidgetTester tester, Group group) async {
    await openGroup(tester, group);
    await openGroupSettings(tester);
  }

  testWidgets('a renamed group has its new name in the list', (tester) async {
    await openSettingsOf(tester, roadTrip());

    expect(typed(tester, groupNameField()), 'Road trip');

    await enter(tester, groupNameField(), 'Summer trip');
    await tap(tester, 'Save');

    expect(find.text('Group saved'), findsOne);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Summer trip'), findsOne);
    expect(find.text('Road trip'), findsNothing);
  });

  testWidgets('someone added later has a zero balance and can share', (
    tester,
  ) async {
    await openSettingsOf(tester, roadTrip());
    await tap(tester, 'Add participant');
    await enter(tester, nameField(3), 'Kim');
    await tap(tester, 'Save');

    expectBalances({'You': r'+$60.00', 'Sam': r'−$30.00', 'Kim': r'$0.00'});

    await tap(tester, 'Add expense');

    expect(sharedByRow('Kim'), findsOne);
  });

  testWidgets('people can swap names', (tester) async {
    await openSettingsOf(tester, roadTrip());
    await enter(tester, nameField(1), 'Jo');
    await enter(tester, nameField(2), 'Sam');
    await tap(tester, 'Save');

    expect(savedNames(), ['Alex', 'Jo', 'Sam']);
  });

  testWidgets('someone can be removed and added again in one go', (
    tester,
  ) async {
    await openSettingsOf(tester, friends());
    await tapOn(tester, find.byTooltip('Remove Sam'));
    await tap(tester, 'Add participant');
    await enter(tester, nameField(2), 'Sam');
    await tap(tester, 'Save');

    expect(savedNames(), ['Alex', 'Jo', 'Sam']);
  });

  testWidgets('a mistake stays visible above the keyboard with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await resize(tester, const Size(560, 800));
    await openSettingsOf(tester, friends());
    await enter(tester, nameField(2), 'Sam');
    await tap(tester, 'Save');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    expect(tester.getBottomLeft(find.text(nameRepeated)).dy, lessThan(500));
  });

  group('a mistake is explained and nothing is saved', () {
    testWidgets('without a group name', (tester) async {
      await openSettingsOf(tester, roadTrip());
      await enter(tester, groupNameField(), ' ');
      await tap(tester, 'Save');

      expect(find.text('Add a name for the group.'), findsOne);
      expect(saved().name, 'Road trip');
    });

    testWidgets('with a repeated name', (tester) async {
      await openSettingsOf(tester, roadTrip());
      await enter(tester, nameField(1), 'jo ');
      await tap(tester, 'Save');

      expect(
        find.descendant(of: nameField(1), matching: find.text(nameRepeated)),
        findsOne,
      );
      expect(hasFocus(tester, nameField(1)), isTrue);
      expect(savedNames(), ['Alex', 'Sam', 'Jo']);

      await enter(tester, nameField(1), 'Samuel');

      expect(find.text(nameRepeated), findsNothing);
    });

    testWidgets('with a new name that is taken', (tester) async {
      await openSettingsOf(tester, roadTrip());
      await tap(tester, 'Add participant');
      await enter(tester, nameField(3), 'Sam');
      await tap(tester, 'Save');

      expect(
        find.descendant(of: nameField(3), matching: find.text(nameRepeated)),
        findsOne,
      );
      expect(savedNames(), ['Alex', 'Sam', 'Jo']);
    });

    testWidgets('when the name of someone in the group is cleared', (
      tester,
    ) async {
      await openSettingsOf(tester, friends());
      await enter(tester, nameField(1), '');
      await tap(tester, 'Save');

      expect(
        find.descendant(of: nameField(1), matching: find.text('Add a name.')),
        findsOne,
      );
      expect(savedNames(), ['Alex', 'Sam', 'Jo']);
    });

    testWidgets('with a new row left empty', (tester) async {
      await openSettingsOf(tester, friends());
      await tap(tester, 'Add participant');
      await tap(tester, 'Save');

      expect(
        find.descendant(of: nameField(3), matching: find.text('Add a name.')),
        findsOne,
      );
      expect(hasFocus(tester, nameField(3)), isTrue);
      expect(savedNames(), ['Alex', 'Sam', 'Jo']);
    });

    testWidgets('when saving fails', (tester) async {
      await openSettingsOf(tester, roadTrip());
      await enter(tester, groupNameField(), 'Summer trip');
      storage.isBroken = true;
      await tap(tester, 'Save');

      expect(find.text('The group wasn’t saved. Try again.'), findsOne);
      expect(typed(tester, groupNameField()), 'Summer trip');

      storage.isBroken = false;
      await tap(tester, 'Save');

      expect(saved().name, 'Summer trip');
    });
  });

  testWidgets('someone in a record stays, and others can be removed', (
    tester,
  ) async {
    await openSettingsOf(tester, roadTrip().addParticipant('Kim'));
    await tapOn(tester, find.byTooltip('Remove Kim'));
    await tapOn(tester, find.byTooltip('Remove Jo'));

    expect(find.text(saveChangesFirst), findsOne);

    await tap(tester, 'Save');

    expect(savedNames(), ['Alex', 'Sam', 'Jo']);
  });

  testWidgets('a reason is shown in full with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await resize(tester, phone);
    await openSettingsOf(
      tester,
      Group.create(id: 1, name: 'Flat')
          .addParticipant('Jo')
          .addExpense(
            title: 'Rent',
            date: CalendarDate(2026, 12, 25),
            contributions: const [Contribution(payerId: 1, amount: 9000)],
            sharedByIds: {1},
          ),
    );
    await tapOn(tester, find.byTooltip('Remove Jo'));

    final reason = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.text(cannotBeRemoved),
        matching: find.byType(RichText),
      ),
    );

    expect(reason.didExceedMaxLines, isFalse);
  });

  group('"you"', () {
    testWidgets('can be someone else', (tester) async {
      await openSettingsOf(tester, roadTrip());

      expectYou(tester, [true, false, false]);

      await tapOn(tester, youButton(1));

      expectYou(tester, [false, true, false]);

      await tap(tester, 'Save');

      expect(find.text(r'You owe $30.00'), findsOne);
      expectBalances({'You': r'−$30.00', 'Alex': r'+$60.00'});
      expect(saved().youId, 2);
    });

    testWidgets('has buttons and names of the same width in every row', (
      tester,
    ) async {
      await resize(tester, phone);
      await openSettingsOf(tester, roadTrip());

      expectYou(tester, [true, false, false]);
      expect(
        tester.getSize(youButton(0)).width,
        tester.getSize(youButton(1)).width,
      );
      expect(
        tester.getSize(nameField(0)).width,
        tester.getSize(nameField(1)).width,
      );
    });

    testWidgets('is cleared by tapping it again', (tester) async {
      await openSettingsOf(tester, roadTrip());
      await tapOn(tester, youButton(0));

      expectYou(tester, [false, false, false]);

      await tap(tester, 'Save');

      expect(find.text('You'), findsNothing);
      expect(saved().youId, isNull);
    });

    testWidgets('is cleared by removing that person, who can come back', (
      tester,
    ) async {
      await openSettingsOf(tester, friends());
      await tapOn(tester, find.byTooltip('Remove Alex'));

      expectYou(tester, [false, false]);

      await tap(tester, 'Add participant');
      await enter(tester, nameField(2), 'Alex');
      await tapOn(tester, youButton(2));
      await tap(tester, 'Save');

      expect(savedNames(), ['Sam', 'Jo', 'Alex']);
      expect(saved().you!.name, 'Alex');
    });

    testWidgets('can be chosen with the keyboard alone', (tester) async {
      await openSettingsOf(tester, roadTrip());
      await tabTo(tester, youButton(1));
      await press(tester, LogicalKeyboardKey.space);

      expectYou(tester, [false, true, false]);
    });

    testWidgets('has a button that tells a screen reader who it is for', (
      tester,
    ) async {
      await openSettingsOf(tester, roadTrip());

      expect(find.bySemanticsLabel('You, Sam'), findsOne);

      await enter(tester, nameField(1), 'Samuel');

      expect(find.bySemanticsLabel('You, Samuel'), findsOne);
    });
  });

  testWidgets('the currency changes at once while there are no records', (
    tester,
  ) async {
    await openSettingsOf(tester, friends());
    await chooseCurrency(tester, searched: 'AFN', name: 'Afghan Afghani');

    expect(rateField(), findsNothing);

    await tap(tester, 'Save');

    expect(find.text('Group saved'), findsOne);
    expect(saved().currency.code, 'AFN');
  });

  group('changing the currency of a group with records', () {
    const question = 'Convert all amounts?';
    const rateNotUsable = 'Enter a rate above zero, such as 0.92.';
    const sameNumbers = 'The numbers stay the same.';

    Group taxi() => friends()
        .addExpense(
          title: 'Taxi',
          date: CalendarDate(2026, 12, 25),
          contributions: const [Contribution(payerId: 1, amount: 1050)],
          sharedByIds: {1, 2, 3},
        )
        .addRepayment(
          fromId: 2,
          toId: 1,
          amount: 100,
          date: CalendarDate(2026, 12, 25),
        );

    Finder example(String text) => find.descendant(
      of: find.byType(ConversionExamples),
      matching: find.textContaining(text),
    );

    int savedTotal() => saved().expenses.single.total;

    Future<void> chooseYen(WidgetTester tester) =>
        chooseCurrency(tester, searched: 'JPY', name: 'Japanese Yen');

    testWidgets('shows examples while typing and warns before saving', (
      tester,
    ) async {
      await openSettingsOf(tester, taxi());

      expect(rateField(), findsNothing);

      await chooseYen(tester);

      expect(typed(tester, rateField()), '1');
      expect(hasFocus(tester, rateField()), isTrue);
      expect(find.text('1 USD ='), findsOne);
      expect(find.text(r'$10.50 → ¥11'), findsOne);

      await enter(tester, rateField(), '150.5');

      expect(example('Taxi'), findsOne);
      expect(find.text(r'$10.50 → ¥1,580'), findsOne);
      expect(example('Sam repaid you'), findsOne);
      expect(find.text(r'$1.00 → ¥151'), findsOne);
      expect(find.text(sameNumbers), findsNothing);

      await tap(tester, 'Save');

      expect(find.text(question), findsOne);
      expect(find.textContaining('1 USD = 150.5 JPY'), findsOne);

      await tap(tester, 'Cancel');

      expect(typed(tester, rateField()), '150.5');
      expect(saved().currency.code, 'USD');
      expect(savedTotal(), 1050);

      await tap(tester, 'Save');
      await tap(tester, 'Convert');

      expect(find.text('Group saved'), findsOne);
      expect(saved().currency.code, 'JPY');
      expectBalances({'You': '+¥902', 'Sam': '−¥376', 'Jo': '−¥526'});
    });

    testWidgets('starts with the rate selected, so that typing replaces it', (
      tester,
    ) async {
      await openSettingsOf(tester, taxi());
      await chooseYen(tester);

      final controller = tester.widget<TextField>(rateField()).controller!;

      expect(controller.selection.textInside(controller.text), '1');
    });

    testWidgets('can swap the rate, which keeps the typed number', (
      tester,
    ) async {
      await openSettingsOf(tester, taxi());
      await chooseCurrency(tester, searched: 'EUR', name: 'Euro');
      await enter(tester, rateField(), '4');
      await tapOn(tester, find.byTooltip('Swap the currencies'));

      expect(typed(tester, rateField()), '4');
      expect(find.text('1 EUR ='), findsOne);
      expect(find.text(r'$10.50 → €2.63'), findsOne);

      await tap(tester, 'Save');

      expect(find.textContaining('1 EUR = 4 USD'), findsOne);

      await tap(tester, 'Convert');

      expect(savedTotal(), 263);
    });

    testWidgets('to an unlisted one and back starts with a rate that keeps '
        'every value', (tester) async {
      await openSettingsOf(tester, taxi());
      await chooseCurrency(tester, searched: 'XYZ', name: 'Use “XYZ”');

      expect(typed(tester, rateField()), '100');
      expect(find.text('1 USD ='), findsOne);
      expect(find.text('\$10.50 → XYZ\u00a01,050'), findsOne);

      await tap(tester, 'Save');

      expect(find.text('Group saved'), findsOne);
      expect(saved().currency, (code: 'XYZ', decimalPlaces: 0));
      expect(savedTotal(), 1050);

      await openGroupSettings(tester);
      await chooseCurrency(tester, searched: 'USD', name: 'US Dollar');

      expect(typed(tester, rateField()), '100');
      expect(find.text('1 USD ='), findsOne);
      expect(find.text('XYZ\u00a01,050 → \$10.50'), findsOne);

      await tap(tester, 'Save');

      expect(saved().currency.code, 'USD');
      expect(savedTotal(), 1050);
    });

    testWidgets('keeps the decimals of an unlisted one chosen again', (
      tester,
    ) async {
      const withDecimals = (code: 'XYZ', decimalPlaces: 2);
      await openSettingsOf(tester, taxi().changeCurrency(withDecimals));
      await chooseCurrency(tester, searched: 'XYZ', name: 'Use “XYZ”');

      expect(rateField(), findsNothing);

      await tap(tester, 'Save');

      expect(saved().currency, withDecimals);
    });

    testWidgets('names the rate in the warning as it was read', (tester) async {
      await openSettingsOf(tester, taxi());
      await chooseYen(tester);
      await enter(tester, rateField(), '1,085');
      await tap(tester, 'Save');

      expect(find.textContaining('1 USD = 1085 JPY'), findsOne);
    });

    testWidgets('does not warn if the numbers stay the same', (tester) async {
      await openSettingsOf(tester, taxi());
      await chooseCurrency(tester, searched: 'EUR', name: 'Euro');

      expect(find.text(r'$10.50 → €10.50'), findsOne);
      expect(find.text(sameNumbers), findsOne);

      await tap(tester, 'Save');

      expect(find.text('Group saved'), findsOne);
      expect(saved().currency.code, 'EUR');
      expect(savedTotal(), 1050);
    });

    testWidgets('does not warn if no amount or share changes its value', (
      tester,
    ) async {
      await openSettingsOf(tester, taxi());
      await chooseYen(tester);
      await enter(tester, rateField(), '150');
      await tap(tester, 'Save');

      expect(find.text('Group saved'), findsOne);
      expect(savedTotal(), 1575);
    });

    testWidgets('calls a group without a currency by its units', (
      tester,
    ) async {
      await openSettingsOf(tester, taxi());
      await chooseCurrency(tester, searched: 'no curr', name: 'No currency');
      await enter(tester, rateField(), '0,5');

      expect(find.text('unit'), findsOne);
      expect(find.text(r'$10.50 → 5.25'), findsOne);
    });

    testWidgets('explains a rate that cannot work', (tester) async {
      await openSettingsOf(tester, taxi());
      await chooseYen(tester);
      for (final rate in ['0', '-5']) {
        await enter(tester, rateField(), rate);

        expect(find.text(rateNotUsable), findsNothing);
        expect(find.textContaining('→'), findsNothing);

        await tap(tester, 'Save');

        expect(find.text(rateNotUsable), findsOne, reason: '"$rate"');
        expect(find.text(question), findsNothing);
      }

      expect(savedTotal(), 1050);
    });

    testWidgets('explains a rate that makes an amount too large', (
      tester,
    ) async {
      await openSettingsOf(tester, taxi());
      await chooseYen(tester);
      await enter(tester, rateField(), '100,000,000,000');
      await tap(tester, 'Save');

      expect(
        find.text(
          'With this rate, an amount becomes more than ¥999,999,999,999.',
        ),
        findsOne,
      );
      expect(savedTotal(), 1050);
    });

    testWidgets('is not needed after choosing the old currency again', (
      tester,
    ) async {
      await openSettingsOf(tester, taxi());
      await chooseYen(tester);
      await enter(tester, rateField(), '150');
      await chooseCurrency(tester, searched: 'USD', name: 'US Dollar');

      expect(rateField(), findsNothing);

      await tap(tester, 'Save');

      expect(saved().currency.code, 'USD');
      expect(savedTotal(), 1050);
    });

    testWidgets('keeps the old amounts and the typed rate if saving fails', (
      tester,
    ) async {
      await openSettingsOf(tester, taxi());
      await enter(tester, groupNameField(), 'Japan');
      await chooseYen(tester);
      await enter(tester, rateField(), '150');
      storage.isBroken = true;
      await tap(tester, 'Save');

      expect(find.text('The group wasn’t saved. Try again.'), findsOne);
      expect(typed(tester, rateField()), '150');
      expect(find.text(r'$10.50 → ¥1,575'), findsOne);
      expect(savedTotal(), 1050);

      storage.isBroken = false;
      await tap(tester, 'Save');

      expect(saved().name, 'Japan');
      expect(savedTotal(), 1575);
    });

    testWidgets('shows only the newest three records as examples', (
      tester,
    ) async {
      var group = taxi();
      for (final (day, title) in ['Museum', 'Lunch', 'Hotel'].indexed) {
        group = group.addExpense(
          title: title,
          date: CalendarDate(2026, 12, 26 + day),
          contributions: const [Contribution(payerId: 1, amount: 3000)],
          sharedByIds: {1, 2, 3},
        );
      }
      await openSettingsOf(tester, group);
      await chooseYen(tester);

      expect(example('→'), findsNWidgets(3));
      expect(example('Hotel'), findsOne);
      expect(example('Lunch'), findsOne);
      expect(example('Museum'), findsOne);
    });

    testWidgets('keeps the typed rate when the window becomes narrow', (
      tester,
    ) async {
      await resize(tester, wideWindow);
      await openSettingsOf(tester, taxi());
      await chooseYen(tester);
      await enter(tester, rateField(), '150');
      await tapOn(tester, find.byTooltip('Swap the currencies'));
      await resize(tester, phone);

      expect(typed(tester, rateField()), '150');
      expect(find.text('1 JPY ='), findsOne);
    });
  });

  testWidgets('a group without people offers to add them', (tester) async {
    await openGroup(tester, Group.create(id: 1, name: 'Road trip'));

    expect(find.text('Add participants to start sharing expenses.'), findsOne);
    expect(find.text('Add expense'), findsNothing);

    await tap(tester, 'Add participants');

    expect(hasFocus(tester, nameField(0)), isTrue);

    await enter(tester, nameField(0), 'Alex');
    await tap(tester, 'Save');

    expect(savedNames(), ['Alex']);
    expect(saved().youId, isNull);
    expect(find.text('Add participants'), findsNothing);
    expect(find.text('Add expense'), findsOne);
  });

  testWidgets('closing asks only if something changed', (tester) async {
    await openSettingsOf(tester, roadTrip());
    await tap(tester, 'Add participant');
    await press(tester, LogicalKeyboardKey.escape);

    expect(find.text('Group settings'), findsNothing);

    await openGroupSettings(tester);
    await tapOn(tester, youButton(1));
    await press(tester, LogicalKeyboardKey.escape);

    expect(find.text('Discard your changes?'), findsOne);

    await tap(tester, 'Discard');

    expect(saved().youId, 1);
  });

  group('a wide window', () {
    testWidgets('shows the settings beside the records', (tester) async {
      await resize(tester, wideWindow);
      await openSettingsOf(tester, roadTrip());

      expect(
        tester.getTopRight(recordTile('Hotel')).dx,
        lessThan(tester.getTopLeft(groupNameField()).dx),
      );
    });

    testWidgets('asks before another form replaces changed settings', (
      tester,
    ) async {
      await resize(tester, wideWindow);
      await openSettingsOf(tester, roadTrip());
      await enter(tester, groupNameField(), 'Summer trip');
      await tapOn(tester, recordTile('Hotel'));

      expect(find.text('Discard your changes?'), findsOne);

      await tap(tester, 'Discard');
      await tapOn(tester, recordTile('Hotel'));

      expect(find.text('Edit expense'), findsOne);

      await openGroupSettings(tester);

      expect(find.text('Edit expense'), findsNothing);
      expect(typed(tester, groupNameField()), 'Road trip');
    });

    testWidgets('keeps everything typed when it becomes narrow', (
      tester,
    ) async {
      await resize(tester, wideWindow);
      await openSettingsOf(tester, roadTrip());
      await enter(tester, groupNameField(), 'Summer trip');
      await tapOn(tester, youButton(1));
      await resize(tester, phone);

      expect(typed(tester, groupNameField()), 'Summer trip');
      expectYou(tester, [false, true, false]);
    });
  });
}
