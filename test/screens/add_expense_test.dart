import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/expense.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/domain/group_currency.dart';
import 'package:sumshare/screens/balances_view.dart';
import 'package:sumshare/screens/records_view.dart';

import 'memory_storage.dart';
import 'screen_actions.dart';

const phone = Size(400, 800);

Group friends({GroupCurrency currency = (code: 'USD', decimalPlaces: 2)}) =>
    Group.create(id: 1, name: 'Road trip', currency: currency)
        .addParticipant('Alex')
        .addParticipant('Sam')
        .addParticipant('Jo')
        .chooseYou(1);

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

  Finder payerChip(String name) => find.widgetWithText(ChoiceChip, name);
  Finder sharedByRow(String name) =>
      find.widgetWithText(CheckboxListTile, name);

  Future<void> tapOn(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Finder amountField() => find.byType(TextField).first;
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
    String? paidBy,
    List<String> without = const [],
    String note = '',
  }) async {
    await tap(tester, 'Add expense');
    await enter(tester, amountField(), amount);
    await enter(tester, titleField(), title);
    await enter(tester, noteField(), note);
    if (paidBy != null) await tapOn(tester, payerChip(paidBy));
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
      await tap(tester, 'Several people paid');
      await enter(tester, paidField('You'), '60');
      await enter(tester, paidField('Sam'), '30');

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
        await enter(tester, amountField(), amount);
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
      await enter(tester, amountField(), '20');
      await enter(tester, titleField(), 'Lunch');
      await tap(tester, 'Clear');
      await tapOn(tester, sharedByRow('Sam'));

      expectShares({'You': null, 'Sam': r'$20.00', 'Jo': null});

      await tap(tester, 'Save');

      expectBalances({'You': r'+$20.00', 'Sam': r'−$20.00', 'Jo': r'$0.00'});
    });
  });

  group('a new expense', () {
    testWidgets('is paid by you and shared by everyone at first', (
      tester,
    ) async {
      await startExpense(tester);

      expect(tester.widget<ChoiceChip>(payerChip('You')).selected, isTrue);
      expect(tester.widget<ChoiceChip>(payerChip('Sam')).selected, isFalse);
      for (final name in ['You', 'Sam', 'Jo']) {
        expect(
          tester.widget<CheckboxListTile>(sharedByRow(name)).value,
          isTrue,
        );
      }
      expectShares({'You': null, 'Sam': null, 'Jo': null});
      expect(find.text('Today'), findsOne);
    });

    testWidgets('is paid by the first person without a "you"', (tester) async {
      storage.groups = [
        Group.create(
          id: 1,
          name: 'Road trip',
        ).addParticipant('Sam').addParticipant('Jo'),
      ];
      await startExpense(tester);

      expect(tester.widget<ChoiceChip>(payerChip('Sam')).selected, isTrue);
      expect(tester.widget<ChoiceChip>(payerChip('Jo')).selected, isFalse);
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
      await enter(tester, amountField(), '0.05');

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
      await enter(tester, amountField(), '90');

      expect(find.textContaining('Everyone takes turns'), findsNothing);
    });

    testWidgets('can have everyone selected again', (tester) async {
      await startExpense(tester);
      await enter(tester, amountField(), '9');
      await tapOn(tester, sharedByRow('Sam'));
      await tapOn(tester, sharedByRow('Jo'));

      expectShares({'You': r'$9.00', 'Sam': null, 'Jo': null});

      await tap(tester, 'Select everyone');

      expectShares({'You': r'$3.00', 'Sam': r'$3.00', 'Jo': r'$3.00'});
    });

    testWidgets('reads each person and share aloud together', (tester) async {
      final semantics = tester.ensureSemantics();
      await startExpense(tester);
      await enter(tester, amountField(), '10');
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
    testWidgets('without an amount', (tester) async {
      await startExpense(tester);
      await enter(tester, titleField(), 'Hotel');
      await tap(tester, 'Save');

      expect(find.text('Enter the amount.'), findsOne);
      expect(typed(tester, titleField()), 'Hotel');
      expect(storage.groups.single.expenses, isEmpty);

      await enter(tester, amountField(), '9');

      expect(find.text('Enter the amount.'), findsNothing);
    });

    testWidgets('without any amount from several people', (tester) async {
      await startExpense(tester);
      await enter(tester, titleField(), 'Hotel');
      await tap(tester, 'Several people paid');
      await enter(tester, paidField('Sam'), '0');
      await tap(tester, 'Save');

      expect(find.text('Enter the amount.'), findsOne);
    });

    for (final text in ['1,200', '12.345', '-5', 'ten', '1.200,50']) {
      testWidgets('with "$text" as the amount', (tester) async {
        await startExpense(tester);
        await enter(tester, titleField(), 'Hotel');
        await enter(tester, amountField(), text);

        expect(find.text('Enter the amount like this: 1234.50'), findsOne);

        await tap(tester, 'Save');

        expect(typed(tester, amountField()), text);
        expect(storage.groups.single.expenses, isEmpty);
      });
    }

    testWidgets('without a title', (tester) async {
      await startExpense(tester);
      await enter(tester, amountField(), '90');
      await tap(tester, 'Save');

      expect(find.text('Add a title.'), findsOne);
      expect(typed(tester, amountField()), '90');
      expect(storage.groups.single.expenses, isEmpty);

      await enter(tester, titleField(), 'Hotel');

      expect(find.text('Add a title.'), findsNothing);
    });

    testWidgets('without anyone sharing it', (tester) async {
      await startExpense(tester);
      await enter(tester, amountField(), '90');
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
      await enter(tester, amountField(), '90');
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

  testWidgets('switching between one payer and several keeps what was typed', (
    tester,
  ) async {
    await startExpense(tester);
    await enter(tester, amountField(), '90.5');
    await enter(tester, titleField(), 'Hotel');
    await enter(tester, noteField(), 'Two nights');
    await tapOn(tester, payerChip('Sam'));
    await tap(tester, 'Several people paid');

    expect(typed(tester, paidField('Sam')), '90.5');
    expect(find.text('90.50'), findsOne);

    await enter(tester, paidField('Sam'), '30.5');
    await enter(tester, paidField('Jo'), '60');

    expect(find.text('90.50'), findsOne);

    await tap(tester, 'One person paid');

    expect(typed(tester, amountField()), '90.50');
    expect(tester.widget<ChoiceChip>(payerChip('Sam')).selected, isTrue);
    expect(typed(tester, titleField()), 'Hotel');
    expect(typed(tester, noteField()), 'Two nights');
  });

  testWidgets('an amount that cannot be read stops the switch to one payer', (
    tester,
  ) async {
    await startExpense(tester);
    await tap(tester, 'Several people paid');
    await enter(tester, paidField('You'), '60');
    await enter(tester, paidField('Sam'), '1,200');
    await tap(tester, 'One person paid');

    expect(typed(tester, paidField('Sam')), '1,200');
    expect(find.text('Enter the amount like this: 1234.50'), findsOne);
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

    const us = Locale('en', 'US'), germany = Locale('de', 'DE');
    const cases = [
      ('USD', 2, us, '1234.5', '\$1,234.50'),
      ('USD', 2, us, '12,50', '\$12.50'),
      ('USD', 2, us, '1 234,50', '\$1,234.50'),
      ('EUR', 2, germany, '1234,5', '1.234,50\u00a0€'),
      ('EUR', 2, germany, '12.50', '12,50\u00a0€'),
      ('EUR', 2, Locale('en', 'DE'), '1234.5', '1.234,50\u00a0€'),
      ('USD', 2, Locale('fr', 'US'), '1234,5', '\$1,234.50'),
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

    testWidgets('can be typed with the digits of the region', (tester) async {
      await openGroup(tester, deviceLocale: const Locale('ar', 'EG'));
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
        ..language = 'ru';
      await openGroup(tester);

      expect(find.text(r'$1,234.50'), findsOne);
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
        await enter(tester, amountField(), '90');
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
      await resize(tester, const Size(1000, 700));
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
      await resize(tester, const Size(1000, 700));
      await startExpense(tester);
      await enter(tester, amountField(), '90');
      await enter(tester, titleField(), 'Hotel');
      await tapOn(tester, sharedByRow('Jo'));
      await resize(tester, phone);

      expect(find.text('Balances'), findsNothing);
      expect(typed(tester, amountField()), '90');
      expect(typed(tester, titleField()), 'Hotel');
      expectShares({'You': r'$45.00', 'Sam': r'$45.00', 'Jo': null});

      await resize(tester, const Size(1000, 700));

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

    for (final size in [phone, const Size(1000, 700)]) {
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
      await resize(tester, const Size(1000, 700));
      await startExpense(tester);
      await tapOn(tester, find.byType(BackButton));

      expect(find.text('Groups'), findsOne);
    });

    testWidgets('asks before the back button in a wide window loses what was '
        'typed', (tester) async {
      await resize(tester, const Size(1000, 700));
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
      await enter(tester, amountField(), '90');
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
    tester.testTextInput.enterText('90');
    await tester.pump();
    await tabTo(tester, titleField());
    tester.testTextInput.enterText('Hotel');
    await tester.pump();
    await tabTo(tester, payerChip('Sam'));
    await press(tester, LogicalKeyboardKey.space);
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

  for (final size in [phone, const Size(1000, 700)]) {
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
      });
    }
  }

  for (final brightness in Brightness.values) {
    testWidgets('everything fits in Russian with large text, $brightness', (
      tester,
    ) async {
      tester.platformDispatcher
        ..platformBrightnessTestValue = brightness
        ..textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await resize(tester, const Size(320, 640));
      await openGroup(tester, deviceLocale: const Locale('ru', 'RU'));

      expect(find.text('Вы в расчёте'), findsOne);

      await tap(tester, 'Добавить расход');
      await tap(tester, 'Сохранить');

      expect(find.text('Введите сумму.'), findsOne);

      await enter(tester, amountField(), '100');
      await enter(
        tester,
        find.widgetWithText(TextField, 'На что потратили?'),
        'Отель',
      );

      expect(
        find.text(
          '100,00\u00a0\$ не делится поровну на 3, поэтому ваша доля больше '
          'на 0,01\u00a0\$. Все доплачивают по очереди. '
          'Следующая очередь: Sam.',
        ),
        findsOne,
      );

      await tapOn(tester, sharedByRow('Jo'));

      expectShares({'Вы': '50,00\u00a0\$', 'Sam': '50,00\u00a0\$', 'Jo': null});

      await tapOn(tester, sharedByRow('Jo'));
      await enter(tester, amountField(), '0,05');

      expect(
        find.text(
          '0,05\u00a0\$ не делится поровну на 3. '
          'Доля больше на 0,01\u00a0\$: вы и Sam. '
          'Все доплачивают по очереди. Следующая очередь: Jo.',
        ),
        findsOne,
      );

      await tapOn(tester, sharedByRow('Jo'));
      await tap(tester, 'Платили несколько человек');
      await enter(tester, paidField('Вы'), '60');
      await enter(tester, paidField('Sam'), '40');
      await tap(tester, 'Сохранить');

      expect(find.text('Вам должны 10,00\u00a0\$'), findsOne);

      await tap(tester, 'Записи');

      expect(find.text('Сегодня'), findsOne);
      expect(find.text('Платят: вы и Sam'), findsOne);
    });
  }
}
