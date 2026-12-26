import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/group_record.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/domain/group_currency.dart';
import 'package:sumshare/screens/balances_view.dart';
import 'package:sumshare/screens/records_view.dart';

import 'expense_actions.dart';
import 'memory_storage.dart';
import 'screen_actions.dart';

void main() {
  late MemoryStorage storage;

  setUp(() => storage = MemoryStorage()..groups = [friends()]);

  Future<void> openGroup(
    WidgetTester tester, {
    Locale deviceLocale = const Locale('en', 'US'),
  }) async {
    await openAppWith(tester, storage, deviceLocale: deviceLocale);
    await tap(tester, 'Road trip');
  }

  Future<void> startExpense(
    WidgetTester tester, {
    Locale deviceLocale = const Locale('en', 'US'),
  }) async {
    await openGroup(tester, deviceLocale: deviceLocale);
    await tap(tester, 'Add expense');
  }

  group('expenses in the confirmed examples', () {
    testWidgets('update every balance after each expense', (tester) async {
      await openGroup(tester);

      expect(find.text('You are settled up'), findsOne);

      await addExpense(tester, 'Hotel', '90');

      expect(find.text(r'You are owed $60.00'), findsOne);
      expectBalances({'You': r'+$60.00', 'Sam': r'−$30.00', 'Jo': r'−$30.00'});

      await addExpense(tester, 'Fuel', '30', paidBy: 'Sam');

      expect(find.text(r'You are owed $50.00'), findsOne);
      expectBalances({'You': r'+$50.00', 'Sam': r'−$10.00', 'Jo': r'−$40.00'});

      await addExpense(
        tester,
        'Dinner',
        '60',
        paidBy: 'Jo',
        without: ['Sam'],
        note: 'Pizza by the harbour',
      );

      expect(find.text(r'You are owed $20.00'), findsOne);
      expectBalances({'You': r'+$20.00', 'Sam': r'−$10.00', 'Jo': r'−$10.00'});
      expect(find.text('Pizza by the harbour'), findsOne);
      expect(find.text('Jo paid'), findsOne);
      expect(find.text(r'$60.00'), findsOne);
      expectAbove(tester, 'Dinner', 'Fuel');
      expectAbove(tester, 'Fuel', 'Hotel');
    });

    testWidgets('leave Jo out of a dinner that Jo skipped', (tester) async {
      await openGroup(tester);
      await addExpense(tester, 'Dinner', '30', without: ['Jo']);

      expectBalances({'You': r'+$15.00', 'Sam': r'−$15.00', 'Jo': r'$0.00'});
    });

    testWidgets('add up what two payers paid for one hotel', (tester) async {
      await startExpense(tester);
      await enter(tester, titleField(), 'Hotel');
      await enter(tester, noteField(), r'Sam paid $20 cash, $10 by card');
      await enter(tester, paidField('You'), '60');
      await enter(tester, paidField('Sam'), '30');

      expect(total('90.00'), findsOne);
      expectShares({'You': r'$30.00', 'Sam': r'$30.00', 'Jo': r'$30.00'});

      await tap(tester, 'Save');

      expectBalances({'You': r'+$30.00', 'Sam': r'$0.00', 'Jo': r'−$30.00'});
      expect(find.text('You and Sam paid'), findsOne);
      expect(find.text(r'$90.00'), findsOne);
      expect(find.text(r'Sam paid $20 cash, $10 by card'), findsOne);
    });

    testWidgets('take turns with the extra cent, also after a restart', (
      tester,
    ) async {
      Future<void> expectExtraCentFor(
        String sentence,
        String title,
        String amount, {
        List<String> without = const [],
      }) async {
        await tap(tester, 'Add expense');
        await enter(tester, paidField('You'), amount);
        await enter(tester, titleField(), title);
        for (final name in without) {
          await tapOn(tester, sharedByRow(name));
        }

        expect(find.text(sentence), findsOne);

        await tap(tester, 'Save');
      }

      await openGroup(tester);
      await expectExtraCentFor(
        r'$10.00 can’t be split evenly between 3 people, so your share is '
            r'$0.01 more. Everyone takes turns, and Sam is next.',
        'Breakfast',
        '10',
      );
      await expectExtraCentFor(
        r'$10.00 can’t be split evenly between 3 people, so Sam’s share is '
            r'$0.01 more. Everyone takes turns, and Jo is next.',
        'Lunch',
        '10',
      );
      await openGroup(tester);
      await expectExtraCentFor(
        r'$5.01 can’t be split evenly between 2 people, so your share is '
            r'$0.01 more. Everyone takes turns, and Sam is next.',
        'Coffee',
        '5.01',
        without: ['Jo'],
      );
      await expectExtraCentFor(
        r'$10.00 can’t be split evenly between 3 people, so Sam’s share is '
            r'$0.01 more. Everyone takes turns, and Jo is next.',
        'Dinner',
        '10',
      );
      await expectExtraCentFor(
        r'$10.00 can’t be split evenly between 3 people, so Jo’s share is '
            r'$0.01 more. Everyone takes turns, and you are next.',
        'Tickets',
        '10',
      );

      expect(
        storage.groups.single.expenses.map(
          (expense) => expense.shareByParticipantId,
        ),
        [
          {1: 334, 2: 333, 3: 333},
          {1: 333, 2: 334, 3: 333},
          {1: 251, 2: 250},
          {1: 333, 2: 334, 3: 333},
          {1: 333, 2: 333, 3: 334},
        ],
      );
      expectBalances({'You': r'+$29.17', 'Sam': r'−$15.84', 'Jo': r'−$13.33'});
    });

    testWidgets('make only Sam owe a lunch paid for Sam', (tester) async {
      await startExpense(tester);
      await enter(tester, paidField('You'), '20');
      await enter(tester, titleField(), 'Lunch');
      await tap(tester, 'Clear');
      await tapOn(tester, sharedByRow('Sam'));

      expectShares({'You': null, 'Sam': r'$20.00', 'Jo': null});

      await tap(tester, 'Save');

      expectBalances({'You': r'+$20.00', 'Sam': r'−$20.00', 'Jo': r'$0.00'});
    });
  });

  group('a new expense', () {
    testWidgets('starts in your row and is shared by everyone', (tester) async {
      await startExpense(tester);

      tester.testTextInput.enterText('90');
      await tester.pump();

      expect(typed(tester, paidField('You')), '90');
      expect(total('90.00'), findsOne);
      for (final name in ['You', 'Sam', 'Jo']) {
        expect(
          tester.widget<CheckboxListTile>(sharedByRow(name)).value,
          isTrue,
        );
      }
      expectShares({'You': r'$30.00', 'Sam': r'$30.00', 'Jo': r'$30.00'});
      expect(find.text('Today'), findsOne);
    });

    testWidgets('starts in the first row without a "you"', (tester) async {
      storage.groups = [
        Group.create(
          id: 1,
          name: 'Road trip',
        ).addParticipant('Sam').addParticipant('Jo'),
      ];
      await startExpense(tester);

      tester.testTextInput.enterText('90');
      await tester.pump();

      expect(typed(tester, paidField('Sam')), '90');
    });

    testWidgets('shows no shares before an amount is typed', (tester) async {
      await startExpense(tester);

      expect(total('0.00'), findsOne);
      expectShares({'You': null, 'Sam': null, 'Jo': null});
    });

    testWidgets('is not covered by the message about the last one', (
      tester,
    ) async {
      await openGroup(tester);
      await addExpense(tester, 'Hotel', '90');

      expect(find.text('Expense saved'), findsOne);

      await tap(tester, 'Add expense');

      expect(find.text('Expense saved'), findsNothing);
    });

    testWidgets('needs someone in the group', (tester) async {
      storage.groups = [Group.create(id: 1, name: 'Road trip')];
      await openGroup(tester);

      expect(find.text('No participants yet'), findsOne);
      expect(find.text('Add expense'), findsNothing);
    });

    testWidgets('can have several people taking an extra cent', (tester) async {
      await startExpense(tester);
      await enter(tester, paidField('You'), '0.05');

      expect(
        find.text(
          r'$0.05 can’t be split evenly between 3 people, so you and Sam each '
          r'have $0.01 more. Everyone takes turns, and Jo is next.',
        ),
        findsOne,
      );
      expectShares({'You': r'$0.02', 'Sam': r'$0.02', 'Jo': r'$0.01'});
    });

    testWidgets('needs no explanation when the split is even', (tester) async {
      await startExpense(tester);
      await enter(tester, paidField('You'), '90');

      expect(find.textContaining('Everyone takes turns'), findsNothing);
    });

    testWidgets('can have everyone selected again', (tester) async {
      await startExpense(tester);
      await enter(tester, paidField('You'), '9');
      await tapOn(tester, sharedByRow('Sam'));
      await tapOn(tester, sharedByRow('Jo'));

      expectShares({'You': r'$9.00', 'Sam': null, 'Jo': null});

      await tap(tester, 'Select everyone');

      expectShares({'You': r'$3.00', 'Sam': r'$3.00', 'Jo': r'$3.00'});
    });

    testWidgets('reads each person and share aloud together', (tester) async {
      final semantics = tester.ensureSemantics();
      await startExpense(tester);
      await enter(tester, paidField('You'), '10');
      await tapOn(tester, sharedByRow('Jo'));

      expect(
        tester.getSemantics(sharedByRow('Sam')),
        isSemantics(
          label: 'Sam\n\$5.00',
          hasCheckedState: true,
          isChecked: true,
        ),
      );
      expect(
        tester.getSemantics(sharedByRow('Jo')),
        isSemantics(label: 'Jo', hasCheckedState: true, isChecked: false),
      );

      semantics.dispose();
    });
  });

  group('a mistake is explained and nothing typed is lost', () {
    Group bigGroup() {
      var group = Group.create(id: 1, name: 'Road trip');
      for (var number = 1; number <= 20; number++) {
        group = group.addParticipant('Friend $number');
      }
      return group;
    }

    testWidgets('without an amount', (tester) async {
      await startExpense(tester);
      await enter(tester, titleField(), 'Hotel');
      await tap(tester, 'Save');

      expect(find.text('Enter the amount.'), findsOne);
      expect(typed(tester, titleField()), 'Hotel');
      expect(storage.groups.single.expenses, isEmpty);

      await enter(tester, paidField('You'), '9');

      expect(find.text('Enter the amount.'), findsNothing);
    });

    for (final text in ['0', '.', ',']) {
      testWidgets('with "$text" as the only amount', (tester) async {
        await startExpense(tester);
        await enter(tester, titleField(), 'Hotel');
        await enter(tester, paidField('Sam'), text);
        await tap(tester, 'Save');

        expect(find.text('Enter the amount.'), findsOne);
      });
    }

    for (final text in [
      '1.200',
      '12.345',
      '-5',
      'ten',
      '1.200,50',
      '12,00,0',
      "12'50",
      '12 50',
      '1,234,56',
    ]) {
      testWidgets('with "$text" as the amount', (tester) async {
        await startExpense(tester);
        await enter(tester, titleField(), 'Hotel');
        await enter(tester, paidField('You'), text);

        expect(
          find.text('This amount can’t be read. Type it like this: 1,234.50'),
          findsOne,
        );

        await tap(tester, 'Save');

        expect(typed(tester, paidField('You')), text);
        expect(storage.groups.single.expenses, isEmpty);
      });
    }

    for (final text in ['1234567890123', '99,999,999,999,999,999,999,999']) {
      testWidgets('with "$text", which is too large', (tester) async {
        await startExpense(tester);
        await enter(tester, paidField('You'), text);

        expect(
          find.text(r'The amount can’t be more than $999,999,999,999.99.'),
          findsOne,
        );
      });
    }

    for (final textScale in [1.0, 2.0]) {
      testWidgets(
        'in view while typing in the lowest visible row with text size '
        '$textScale',
        (tester) async {
          storage.groups = [bigGroup()];
          await resize(tester, phone);
          await startExpense(tester);
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          await tester.pumpAndSettle();
          await Scrollable.ensureVisible(
            tester.element(paidField('Friend 15')),
            alignment: 1,
          );
          await tester.pumpAndSettle();
          await enter(tester, paidField('Friend 15'), 'ten');

          expect(
            find.textContaining('This amount can’t be read.').hitTestable(),
            findsOne,
          );
        },
      );
    }

    for (final size in [phone, wideWindow]) {
      testWidgets('next to the amount in a big group, $size', (tester) async {
        storage.groups = [bigGroup()];
        await resize(tester, size);
        await startExpense(tester);
        await enter(tester, titleField(), 'Hotel');
        await tester.ensureVisible(paidField('Friend 20'));
        await enter(tester, paidField('Friend 20'), 'ten');
        final problem = find.textContaining('This amount can’t be read.');

        expect(problem.hitTestable(), findsOne);

        await tester.ensureVisible(find.text('Paid by'));
        await tester.pumpAndSettle();

        expect(problem.hitTestable(), findsNothing);

        await tap(tester, 'Save');

        expect(problem.hitTestable(), findsOne);
      });
    }

    testWidgets('without a title', (tester) async {
      await startExpense(tester);
      await enter(tester, paidField('You'), '90');
      await tap(tester, 'Save');

      expect(find.text('Add a title.'), findsOne);
      expect(typed(tester, paidField('You')), '90');
      expect(storage.groups.single.expenses, isEmpty);

      await enter(tester, titleField(), 'Hotel');

      expect(find.text('Add a title.'), findsNothing);
    });

    testWidgets('without anyone sharing it', (tester) async {
      await startExpense(tester);
      await enter(tester, paidField('You'), '90');
      await enter(tester, titleField(), 'Hotel');
      await tap(tester, 'Clear');
      await tap(tester, 'Save');

      expect(
        find.text('Pick at least one person to share it.').hitTestable(),
        findsOne,
      );
      expect(storage.groups.single.expenses, isEmpty);
    });

    testWidgets('when saving fails', (tester) async {
      await startExpense(tester);
      await enter(tester, paidField('You'), '90');
      await enter(tester, titleField(), 'Hotel');
      storage.isBroken = true;
      await tap(tester, 'Save');

      expect(find.text('The expense wasn’t saved. Try again.'), findsOne);
      expect(find.text('Expense saved'), findsNothing);
      expect(typed(tester, titleField()), 'Hotel');

      storage.isBroken = false;
      await tap(tester, 'Save');

      expect(find.text('Expense saved'), findsOne);
      expect(storage.groups.single.expenses.single.title, 'Hotel');
    });
  });

  group('amounts', () {
    Future<void> expectShown(
      WidgetTester tester, {
      required GroupCurrency currency,
      required Locale deviceLocale,
      required String typed,
      required String shown,
    }) async {
      storage.groups = [friends(currency: currency)];
      await openGroup(tester, deviceLocale: deviceLocale);
      await addExpense(tester, 'Hotel', typed);

      expect(find.text(shown), findsOne);
    }

    const us = Locale('en', 'US'), germany = Locale('en', 'DE');
    const india = Locale('en', 'IN'), france = Locale('en', 'FR');
    const egypt = Locale('en', 'EG'), switzerland = Locale('en', 'CH');
    const cases = [
      ('USD', 2, us, '1234.5', '\$1,234.50'),
      ('USD', 2, us, '12,50', '\$12.50'),
      ('USD', 2, us, '1 234,50', '\$1,234.50'),
      ('EUR', 2, germany, '1234,5', '1.234,50\u00a0€'),
      ('EUR', 2, germany, '12.50', '12,50\u00a0€'),
      ('JPY', 0, us, '1575', '¥1,575'),
      ('KWD', 3, us, '1.2', 'KWD\u00a01.200'),
      ('CHF', 2, us, '90', 'Fr.\u00a090.00'),
      ('XYZ', 2, us, '90', 'XYZ\u00a090.00'),
      (null, 2, us, '90', '90.00'),
      ('USD', 2, us, '999999999999.99', '\$999,999,999,999.99'),
    ];
    for (final (code, decimalPlaces, deviceLocale, typed, shown) in cases) {
      testWidgets(
        'typed as "$typed" are shown as "$shown" on a $deviceLocale device',
        (tester) => expectShown(
          tester,
          currency: (code: code, decimalPlaces: decimalPlaces),
          deviceLocale: deviceLocale,
          typed: typed,
          shown: shown,
        ),
      );
    }

    const typedAmounts = [
      (us, '1234', '1,234', 123400),
      (us, '1234567.5', '1,234,567.50', 123456750),
      (us, '12,50', '12.50', 1250),
      (us, '1,200', '1,200', 120000),
      (us, '1,200.50', '1,200.50', 120050),
      (us, '1234,5', '1,234.50', 123450),
      (us, '1 234', '1,234', 123400),
      (us, '0.05', '0.05', 5),
      (us, '0000000000012', '12', 1200),
      (switzerland, '1’234.5', "1'234.50", 123450),
      (germany, '1234,5', '1.234,50', 123450),
      (germany, '1234.5', '1.234,50', 123450),
      (india, '1234567', '12,34,567', 123456700),
      (france, '1234,5', '1\u202f234,50', 123450),
      (egypt, '١٢٣٤', '١٬٢٣٤', 123400),
    ];
    for (final (deviceLocale, text, afterwards, saved) in typedAmounts) {
      testWidgets('typed as "$text" on a $deviceLocale device become '
          '"$afterwards" when you leave the field', (tester) async {
        await startExpense(tester, deviceLocale: deviceLocale);
        await enter(tester, paidField('You'), text);

        expect(typed(tester, paidField('You')), text);

        await enter(tester, titleField(), 'Hotel');

        expect(typed(tester, paidField('You')), afterwards);

        await tap(tester, 'Save');

        expect(storage.groups.single.expenses.single.total, saved);
      });
    }

    testWidgets('have no separators while they are changed', (tester) async {
      await startExpense(tester);
      await enter(tester, paidField('You'), '1234');
      await enter(tester, titleField(), 'Hotel');
      final end = tester.getRect(paidField('You')).centerRight;
      await tester.tapAt(end - const Offset(4, 0));
      await tester.pumpAndSettle();
      final value = tester
          .widget<TextField>(paidField('You'))
          .controller!
          .value;

      expect(value.text, '1234');
      expect(value.selection.extentOffset, 4);
    });

    testWidgets('stay the same when the region of the device changes', (
      tester,
    ) async {
      const dinar = (code: 'KWD', decimalPlaces: 3);
      storage.groups = [friends(currency: dinar)];
      await startExpense(tester);
      await enter(tester, paidField('You'), '1200');
      await enter(tester, titleField(), 'Hotel');
      tester.platformDispatcher
        ..localeTestValue = germany
        ..localesTestValue = [germany];
      await tester.pumpAndSettle();
      await tap(tester, 'Save');

      expect(storage.groups.single.expenses.single.total, 1200000);
    });

    testWidgets('can be typed with the digits of the region', (tester) async {
      await openGroup(tester, deviceLocale: egypt);
      await addExpense(tester, 'Hotel', '١٢٫٥');

      expect(storage.groups.single.expenses.single.total, 1250);
    });

    testWidgets('follow the device region, not the chosen language', (
      tester,
    ) async {
      storage
        ..groups = [
          friends().addExpense(
            title: 'Hotel',
            date: CalendarDate(2026, 12, 25),
            contributions: const [Contribution(payerId: 1, amount: 123450)],
            sharedByIds: {1},
          ),
        ]
        ..language = 'en';
      await openGroup(tester, deviceLocale: const Locale('en', 'DE'));

      expect(find.text('1.234,50\u00a0\$'), findsOne);
    });
  });

  group('dates', () {
    final christmas = Clock.fixed(DateTime(2026, 12, 25, 23, 30));

    Group withExpenseOn(Group group, CalendarDate date, String title) =>
        group.addExpense(
          title: title,
          date: date,
          contributions: const [Contribution(payerId: 1, amount: 900)],
          sharedByIds: {1, 2, 3},
        );

    testWidgets('are headings, and the newest comes first', (tester) async {
      var group = withExpenseOn(friends(), CalendarDate(2026, 12, 18), 'Hotel');
      group = withExpenseOn(group, CalendarDate(2026, 12, 25), 'Breakfast');
      group = withExpenseOn(group, CalendarDate(2025, 12, 31), 'Flight');
      group = withExpenseOn(group, CalendarDate(2026, 12, 24), 'Fuel');
      group = withExpenseOn(group, CalendarDate(2026, 12, 25), 'Lunch');
      storage.groups = [group];
      await withClock(christmas, () => openGroup(tester));

      const inOrder = [
        'Today',
        'Lunch',
        'Breakfast',
        'Yesterday',
        'Fuel',
        'Fri, Dec 18',
        'Hotel',
        'Wed, Dec 31, 2025',
        'Flight',
      ];
      for (var index = 1; index < inOrder.length; index++) {
        expectAbove(tester, inOrder[index - 1], inOrder[index]);
      }
    });

    testWidgets('can be chosen for a new expense', (tester) async {
      await withClock(christmas, () async {
        await startExpense(tester);
        await enter(tester, paidField('You'), '90');
        await enter(tester, titleField(), 'Hotel');
        await tap(tester, 'Today');
        await tap(tester, '18');
        await tap(tester, 'OK');

        expect(find.text('Fri, Dec 18'), findsOne);

        await tap(tester, 'Save');
      });

      expect(find.text('Fri, Dec 18'), findsOne);
      expect(
        storage.groups.single.expenses.single.date,
        CalendarDate(2026, 12, 18),
      );
    });

    testWidgets('move on when the app is opened again the next day', (
      tester,
    ) async {
      storage.groups = [
        withExpenseOn(friends(), CalendarDate(2026, 12, 25), 'Lunch'),
      ];
      await withClock(christmas, () => openGroup(tester));

      expect(find.text('Today'), findsOne);

      final nextDay = Clock.fixed(DateTime(2026, 12, 26, 8));
      await withClock(nextDay, () async {
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await tester.pumpAndSettle();
      });

      expect(find.text('Yesterday'), findsOne);
      expect(find.text('Today'), findsNothing);
    });
  });

  testWidgets('the group list shows your balance in each group', (
    tester,
  ) async {
    Group withDebt(int id, String name, {required int payerId}) =>
        Group.create(
              id: id,
              name: name,
              currency: (code: 'USD', decimalPlaces: 2),
            )
            .addParticipant('Alex')
            .addParticipant('Sam')
            .chooseYou(1)
            .addExpense(
              title: 'Lunch',
              date: CalendarDate(2026, 12, 25),
              contributions: [Contribution(payerId: payerId, amount: 2000)],
              sharedByIds: {1, 2},
            );
    storage.groups = [
      Group.create(id: 4, name: 'Office').addParticipant('Robin'),
      Group.create(id: 3, name: 'Flat').addParticipant('Alex').chooseYou(1),
      withDebt(2, 'Party', payerId: 2),
      withDebt(1, 'Road trip', payerId: 1),
    ];
    await openAppWith(tester, storage);

    expectBalances({
      'Road trip': r'+$10.00',
      'Party': r'−$10.00',
      'Flat': 'Settled',
    });
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Office'),
        matching: find.byType(Text),
      ),
      findsExactly(2),
    );
  });

  group('the layout', () {
    testWidgets('has tabs for balances and records in a narrow window', (
      tester,
    ) async {
      await resize(tester, phone);
      await openGroup(tester);
      await addExpense(tester, 'Hotel', '90');

      expect(find.text(r'You are owed $60.00'), findsOne);
      expect(find.text('Hotel'), findsNothing);

      await tap(tester, 'Records');

      expect(find.text('Hotel'), findsOne);
      expect(find.text(r'You are owed $60.00'), findsNothing);
    });

    testWidgets('keeps the records beside the form in a wide window', (
      tester,
    ) async {
      await resize(tester, wideWindow);
      await openGroup(tester);
      await addExpense(tester, 'Hotel', '90');
      await tap(tester, 'Add expense');

      expect(find.text('New expense'), findsOne);
      expect(
        tester.getTopRight(find.text('Hotel')).dx,
        lessThan(tester.getTopLeft(find.text('New expense')).dx),
      );
    });

    testWidgets('can change without losing what was typed', (tester) async {
      await resize(tester, wideWindow);
      await startExpense(tester);
      await enter(tester, paidField('You'), '90');
      await enter(tester, titleField(), 'Hotel');
      await tapOn(tester, sharedByRow('Jo'));
      await resize(tester, phone);

      expect(find.text('Balances'), findsNothing);
      expect(typed(tester, paidField('You')), '90');
      expect(typed(tester, titleField()), 'Hotel');
      expectShares({'You': r'$45.00', 'Sam': r'$45.00', 'Jo': null});

      await resize(tester, wideWindow);

      expect(typed(tester, titleField()), 'Hotel');

      await tap(tester, 'Save');
      await resize(tester, phone);

      expect(find.text(r'You are owed $45.00'), findsOne);
    });
  });

  group('closing the form', () {
    testWidgets('does not ask if nothing was typed', (tester) async {
      await startExpense(tester);
      await tapOn(tester, find.byType(CloseButton));

      expect(find.text('New expense'), findsNothing);
      expect(find.text('You are settled up'), findsOne);
    });

    testWidgets('asks before losing what was typed', (tester) async {
      await startExpense(tester);
      await enter(tester, titleField(), 'Hotel');
      await tapOn(tester, find.byType(CloseButton));

      expect(find.text('Discard this expense?'), findsOne);

      await tap(tester, 'Keep editing');

      expect(typed(tester, titleField()), 'Hotel');

      await tapOn(tester, find.byType(CloseButton));
      await tap(tester, 'Discard');

      expect(find.text('New expense'), findsNothing);
      expect(find.text('You are settled up'), findsOne);
    });

    for (final size in [phone, wideWindow]) {
      testWidgets('with the system back button stays in the group, $size', (
        tester,
      ) async {
        await resize(tester, size);
        await startExpense(tester);
        await enter(tester, titleField(), 'Hotel');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Discard this expense?'), findsOne);

        await tap(tester, 'Discard');

        expect(find.text('New expense'), findsNothing);
        expect(find.text('Road trip'), findsOne);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Groups'), findsOne);
      });

      testWidgets('leaves a back button that leads to the groups, $size', (
        tester,
      ) async {
        await resize(tester, size);
        await startExpense(tester);
        await tapOn(tester, find.byType(CloseButton));
        await tapOn(tester, find.byType(BackButton));

        expect(find.text('Groups'), findsOne);
      });
    }

    testWidgets('leads straight to the groups with the back button in a wide '
        'window', (tester) async {
      await resize(tester, wideWindow);
      await startExpense(tester);
      await tapOn(tester, find.byType(BackButton));

      expect(find.text('Groups'), findsOne);
    });

    testWidgets('asks before the back button in a wide window loses what was '
        'typed', (tester) async {
      await resize(tester, wideWindow);
      await startExpense(tester);
      await enter(tester, titleField(), 'Hotel');
      await tapOn(tester, find.byType(BackButton));

      expect(find.text('Discard this expense?'), findsOne);

      await tap(tester, 'Keep editing');

      expect(typed(tester, titleField()), 'Hotel');
    });

    testWidgets('waits for a save that is still running', (tester) async {
      final saving = Completer<void>();
      storage.saveDelay = saving.future;
      await startExpense(tester);
      await enter(tester, paidField('You'), '90');
      await enter(tester, titleField(), 'Hotel');
      await tester.tap(find.text('Save'));
      await tester.pump();
      await press(tester, LogicalKeyboardKey.escape);

      expect(find.text('Discard this expense?'), findsNothing);
      expect(find.text('Expense saved'), findsNothing);

      saving.complete();
      await tester.pumpAndSettle();

      expect(find.text('Expense saved'), findsOne);
      expect(storage.groups.single.expenses, hasLength(1));
    });
  });

  testWidgets('the keyboard alone can add an expense', (tester) async {
    await openGroup(tester);
    await tabTo(tester, find.widgetWithText(FilledButton, 'Add expense'));
    await press(tester, LogicalKeyboardKey.space);
    await tabTo(tester, paidField('Sam'));
    tester.testTextInput.enterText('90');
    await tester.pump();
    await tabTo(tester, titleField());
    tester.testTextInput.enterText('Hotel');
    await tester.pump();
    await tabTo(tester, sharedByRow('Jo'));
    await press(tester, LogicalKeyboardKey.space);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expectBalances({'You': r'−$45.00', 'Sam': r'+$45.00', 'Jo': r'$0.00'});

    await tabTo(tester, find.widgetWithText(FilledButton, 'Add expense'));
    await press(tester, LogicalKeyboardKey.space);
    await press(tester, LogicalKeyboardKey.escape);

    expect(find.text('New expense'), findsNothing);

    await press(tester, LogicalKeyboardKey.escape);

    expect(find.text('Groups'), findsOne);
  });

  for (final size in [phone, wideWindow]) {
    for (final key in [
      LogicalKeyboardKey.pageDown,
      LogicalKeyboardKey.arrowDown,
    ]) {
      testWidgets('${key.keyLabel} scrolls long lists, $size', (tester) async {
        var group = Group.create(id: 1, name: 'Road trip');
        for (var number = 1; number <= 40; number++) {
          group = group
              .addParticipant('Person $number')
              .addExpense(
                title: 'Expense $number',
                date: CalendarDate(2026, 12, 25),
                contributions: const [Contribution(payerId: 1, amount: 100)],
                sharedByIds: {1},
              );
        }
        storage.groups = [group];
        await resize(tester, size);
        await openGroup(tester);
        await tabTo(tester, find.byType(BalancesView));
        for (var presses = 0; presses < 10; presses++) {
          await press(tester, key);
        }

        expect(find.text('Person 1').hitTestable(), findsNothing);

        if (size == phone) await tap(tester, 'Records');
        await tabTo(tester, find.byType(RecordsView));
        for (var presses = 0; presses < 10; presses++) {
          await press(tester, key);
        }

        expect(find.text('Expense 40').hitTestable(), findsNothing);
        if (key == LogicalKeyboardKey.pageDown) {
          expect(find.text('Expense 1').hitTestable(), findsOne);
        }
      });
    }
  }
}
