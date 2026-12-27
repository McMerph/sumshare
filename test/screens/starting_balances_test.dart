import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/domain/group_record.dart';
import 'package:sumshare/screens/starting_debt_row.dart';

import 'expense_actions.dart';
import 'group_settings_actions.dart';
import 'memory_storage.dart';
import 'screen_actions.dart';
import 'starting_balances_actions.dart';

void main() {
  late MemoryStorage storage;

  setUp(() => storage = MemoryStorage());

  Group saved() => storage.groups.single;

  Future<void> startGroup(
    WidgetTester tester, {
    List<String> names = const ['Alex', 'Sam', 'Jo'],
  }) async {
    await openAppWith(tester, storage);
    await tap(tester, 'New group');
    await enter(tester, groupNameField(), 'Flat');
    for (final (position, name) in names.indexed) {
      if (position > 1) await tap(tester, 'Add participant');
      await enter(tester, nameField(position), name);
    }
  }

  Future<void> openSettingsOf(WidgetTester tester, Group group) async {
    storage.groups = [group];
    await openAppWith(tester, storage);
    await tap(tester, group.name);
    await openGroupSettings(tester);
  }

  Group flat() => friends().setStartingBalances({1: 5000, 2: -1000, 3: -4000});

  group('starting balances', () {
    testWidgets('appear once two people have names', (tester) async {
      await startGroup(tester, names: ['Alex']);

      expect(find.text('Starting balances'), findsNothing);

      await enter(tester, nameField(1), 'Sam');

      expect(find.text('Starting balances'), findsOne);
      expectStartingBalances({'Alex': '0.00', 'Sam': 'owes 0.00'});
    });

    testWidgets('are typed for everyone but one, and count in the group', (
      tester,
    ) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '10');
      await enter(tester, balanceField('Jo'), '40');

      expectStartingBalances({'Alex': 'is owed 50.00'});

      await tap(tester, 'Create');

      expectBalances({'You': r'+$50.00', 'Sam': r'−$10.00', 'Jo': r'−$40.00'});
      expect(find.text(r'Jo pays you $40.00'), findsOne);
      expect(find.text(r'Sam pays you $10.00'), findsOne);
      expect(saved().hasRecords, isFalse);
    });

    testWidgets('can be what someone is owed', (tester) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '10');
      await enter(tester, balanceField('Jo'), '40');
      await chooseDirection(tester, 'Sam', 'is owed');
      await chooseDirection(tester, 'Jo', 'is owed');

      expectStartingBalances({
        'Alex': 'owes 50.00',
        'Sam': 'is owed 10.00',
        'Jo': 'is owed 40.00',
      });

      await tap(tester, 'Create');

      expect(saved().balanceByParticipantId, {1: -5000, 2: 1000, 3: 4000});
    });

    testWidgets('are explained and not saved if one cannot be read', (
      tester,
    ) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '10');
      await enter(tester, balanceField('Jo'), 'forty');

      expect(
        find.text('This amount can’t be read. Type it like this: 1,234.50'),
        findsOne,
      );
      expect(
        find.descendant(
          of: startingBalanceRow('Alex'),
          matching: find.textContaining(RegExp(r'\d')),
        ),
        findsNothing,
      );

      await tap(tester, 'Create');

      expect(storage.groups, isEmpty);
      expect(hasFocus(tester, balanceField('Jo')), isTrue);
    });

    testWidgets('are explained and not saved if the calculated one is too '
        'large', (tester) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '999999999999');
      await enter(tester, balanceField('Jo'), '999999999999');

      expect(
        find.descendant(
          of: startingBalanceRow('Alex'),
          matching: find.text(
            r'The amount can’t be more than $999,999,999,999.99.',
          ),
        ),
        findsOne,
      );

      await tap(tester, 'Create');

      expect(storage.groups, isEmpty);
      expect(hasFocus(tester, autoButton('Alex')), isTrue);
    });

    testWidgets('are kept while a name is typed again', (tester) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '10');
      await enter(tester, nameField(1), '');

      expect(startingBalanceRow('Sam'), findsNothing);
      expectStartingBalances({'Alex': 'is owed 10.00'});

      await enter(tester, nameField(1), 'Samuel');

      expectStartingBalances({'Alex': 'is owed 10.00', 'Samuel': 'owes 10.00'});
    });

    testWidgets('can be corrected later, also with expenses', (tester) async {
      await openSettingsOf(
        tester,
        flat().addExpense(
          title: 'Hotel',
          date: CalendarDate(2026, 12, 25),
          contributions: const [Contribution(payerId: 2, amount: 3000)],
          sharedByIds: {1, 2, 3},
        ),
      );

      expectStartingBalances({
        'Alex': 'is owed 50.00',
        'Sam': 'owes 10.00',
        'Jo': 'owes 40.00',
      });

      await enter(tester, balanceField('Sam'), '20');
      await tap(tester, 'Save');

      expectBalances({'You': r'+$50.00', 'Sam': '\$0.00', 'Jo': r'−$50.00'});
    });

    testWidgets('are asked about before they are lost', (tester) async {
      await openSettingsOf(tester, flat());
      await tapOn(tester, autoButton('Jo'));
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(find.text('Add expense'), findsOne);

      await openGroupSettings(tester);
      await enter(tester, balanceField('Sam'), '20');
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(find.text('Discard your changes?'), findsOne);
    });

    testWidgets('keep someone in the group until they are zero', (
      tester,
    ) async {
      await openSettingsOf(tester, flat());
      await tapOn(tester, find.byTooltip('Remove Sam'));

      expect(find.text('Continue without Sam?'), findsOne);

      await tap(tester, 'Cancel');

      await enter(tester, balanceField('Sam'), '0');
      await tapOn(tester, find.byTooltip('Remove Sam'));
      await tap(tester, 'Save');

      expect(saved().participants.map((participant) => participant.name), [
        'Alex',
        'Jo',
      ]);
      expect(saved().balanceByParticipantId, {1: 4000, 3: -4000});
    });
  });

  group('"Auto"', () {
    testWidgets('moves to another row without changing any amount', (
      tester,
    ) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '10');
      await enter(tester, balanceField('Jo'), '40');

      expectAuto(tester, 'Alex');

      await tapOn(tester, autoButton('Jo'));

      expectAuto(tester, 'Jo');
      expectStartingBalances({
        'Alex': 'is owed 50.00',
        'Sam': 'owes 10.00',
        'Jo': 'owes 40.00',
      });

      await enter(tester, balanceField('Alex'), '60');

      expectStartingBalances({'Jo': 'owes 50.00'});

      await tapOn(tester, autoButton('Jo'));

      expectAuto(tester, 'Jo');
    });

    testWidgets('follows "you" until a row is chosen', (tester) async {
      await startGroup(tester);
      await tapOn(tester, youButton(1));

      expectAuto(tester, 'Sam');

      await tapOn(tester, youButton(1));

      expectAuto(tester, 'Alex');

      await tapOn(tester, autoButton('Jo'));
      await tapOn(tester, youButton(1));

      expectAuto(tester, 'Jo');
    });

    testWidgets('goes back to "you" when its person is removed', (
      tester,
    ) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '10');
      await tapOn(tester, autoButton('Jo'));
      await enter(tester, balanceField('Alex'), '5');
      await tapOn(tester, find.byTooltip('Remove Jo'));

      expectAuto(tester, 'Alex');
      expectStartingBalances({'Alex': 'is owed 10.00', 'Sam': 'owes 10.00'});
    });

    testWidgets('stays while an amount cannot be read, so nothing is lost', (
      tester,
    ) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '10');
      await enter(tester, balanceField('Jo'), '4.0.0');
      await tapOn(tester, autoButton('Sam'));

      expectAuto(tester, 'Alex');
      expect(hasFocus(tester, balanceField('Jo')), isTrue);

      await enter(tester, nameField(0), '');
      await enter(tester, nameField(0), 'Alex');
      await enter(tester, balanceField('Jo'), '40');

      expectAuto(tester, 'Alex');
      expectStartingBalances({
        'Alex': 'is owed 50.00',
        'Sam': 'owes 10.00',
        'Jo': 'owes 40',
      });
    });

    testWidgets('has the same width in every row', (tester) async {
      await resize(tester, phone);
      await startGroup(tester);

      expect(
        tester.getSize(autoButton('Alex')).width,
        tester.getSize(autoButton('Sam')).width,
      );
      expect(
        tester.getTopLeft(balanceField('Sam')).dx,
        tester.getTopLeft(balanceField('Jo')).dx,
      );
    });

    testWidgets('explains itself and works with the keyboard', (tester) async {
      await startGroup(tester);

      expect(
        find.byTooltip('Calculated from the other balances'),
        findsNWidgets(3),
      );

      await tapOn(tester, balanceField('Sam'));
      await tabTo(tester, autoButton('Sam'));
      await press(tester, LogicalKeyboardKey.space);

      expectAuto(tester, 'Sam');
      expect(hasFocus(tester, autoButton('Sam')), isTrue);
    });
  });

  group('who owes whom', () {
    Future<void> showDebts(WidgetTester tester) => tap(tester, 'Who owes whom');

    testWidgets('starts with the debts of the typed balances, and changes none '
        'of them', (tester) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '10');
      await enter(tester, balanceField('Jo'), '40');
      const balances = {
        'Alex': 'is owed 50.00',
        'Sam': 'owes 10.00',
        'Jo': 'owes 40.00',
      };
      await showDebts(tester);

      expectDebts(tester, ['Jo owes Alex 40.00', 'Sam owes Alex 10.00']);
      expectStartingBalances(balances);
      expect(find.text('Auto'), findsNothing);

      await tap(tester, 'Balances');

      expectAuto(tester, 'Alex');
      expectStartingBalances(balances);
    });

    testWidgets('becomes balances, which are saved', (tester) async {
      await startGroup(tester);
      await showDebts(tester);
      await tap(tester, 'Add debt');

      expectDebts(tester, ['Sam owes Alex ']);

      await enter(tester, debtAmount(0), '10');
      await tap(tester, 'Add debt');
      await chooseInDebt(tester, 1, from: 'Jo');
      await chooseInDebt(tester, 1, to: 'Sam');
      await enter(tester, debtAmount(1), '10');

      expectStartingBalances({
        'Alex': 'is owed 10.00',
        'Sam': '0.00',
        'Jo': 'owes 10.00',
      });

      await tap(tester, 'Create');

      expect(saved().balanceByParticipantId, {1: 1000, 2: 0, 3: -1000});

      await openGroupSettings(tester);

      expectAuto(tester, 'Alex');
      expect(find.text('Debts'), findsNothing);
    });

    testWidgets('can lose a debt', (tester) async {
      await openSettingsOf(tester, flat());
      await showDebts(tester);
      await tapOn(tester, find.byTooltip('Remove debt').first);

      expectDebts(tester, ['Sam owes Alex 10.00']);
      expectStartingBalances({'Alex': 'is owed 10.00', 'Jo': '0.00'});
    });

    testWidgets('keeps the other balances when someone who only passes money '
        'on is removed', (tester) async {
      await startGroup(tester);
      await tap(tester, 'Who owes whom');
      await tap(tester, 'Add debt');
      await chooseInDebt(tester, 0, from: 'Sam', to: 'Alex');
      await enter(tester, debtAmount(0), '10');
      await tap(tester, 'Add debt');
      await chooseInDebt(tester, 1, from: 'Jo');
      await chooseInDebt(tester, 1, to: 'Sam');
      await enter(tester, debtAmount(1), '10');

      expectStartingBalances({'Sam': '0.00'});

      await tapOn(tester, find.byTooltip('Remove Sam'));

      expectStartingBalances({'Alex': 'is owed 10.00', 'Jo': 'owes 10.00'});
      expectDebts(tester, ['Jo owes Alex 10.00']);
    });

    testWidgets('explains a debt without an amount instead of saving it', (
      tester,
    ) async {
      await startGroup(tester);
      await showDebts(tester);
      await tap(tester, 'Add debt');
      await tap(tester, 'Create');

      expect(
        find.descendant(of: debt(0), matching: find.text('Enter the amount.')),
        findsOne,
      );
      expect(hasFocus(tester, debtAmount(0)), isTrue);
      expect(storage.groups, isEmpty);
    });

    testWidgets('stays open while an amount cannot be read', (tester) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), 'ten');
      await showDebts(tester);

      expect(find.byType(StartingDebtRow), findsNothing);
      expect(hasFocus(tester, balanceField('Sam')), isTrue);

      await enter(tester, balanceField('Sam'), '10');
      await showDebts(tester);
      await enter(tester, debtAmount(0), 'ten');
      await tap(tester, 'Balances');

      expect(hasFocus(tester, debtAmount(0)), isTrue);
      expect(find.text('Auto'), findsNothing);
    });

    testWidgets('follows the names and people of the form', (tester) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '10');
      await enter(tester, balanceField('Jo'), '40');
      await showDebts(tester);
      await enter(tester, nameField(1), '');
      await enter(tester, nameField(1), 'Samuel');

      expectDebts(tester, ['Jo owes Alex 40.00', 'Samuel owes Alex 10.00']);

      await tapOn(tester, find.byTooltip('Remove Samuel'));

      expectDebts(tester, ['Jo owes Alex 40.00']);
      expectStartingBalances({'Alex': 'is owed 40.00', 'Jo': 'owes 40.00'});
    });
  });

  group('choosing another currency', () {
    const question = 'Convert all amounts?';

    Future<void> chooseYen(WidgetTester tester) =>
        chooseCurrency(tester, searched: 'JPY', name: 'Japanese Yen');

    testWidgets('converts what was typed for a new group', (tester) async {
      await startGroup(tester);
      await enter(tester, balanceField('Jo'), '45');
      await chooseYen(tester);

      expect(typed(tester, rateField()), '1');
      expect(hasFocus(tester, rateField()), isTrue);
      expectStartingBalances({'Alex': 'is owed 45', 'Jo': 'owes 45'});
      expect(balanceField('Jo'), findsNothing);
      expect(find.text('Auto'), findsNothing);
      expect(find.text('Who owes whom'), findsNothing);

      await enter(tester, rateField(), '150');

      expectStartingBalances({'Alex': 'is owed 6,750', 'Jo': 'owes 6,750'});

      await tap(tester, 'Create');

      expect(saved().currency.code, 'JPY');
      expect(saved().balanceByParticipantId, {1: 6750, 2: 0, 3: -6750});
    });

    testWidgets('shows no numbers while the rate cannot be used', (
      tester,
    ) async {
      await startGroup(tester);
      await enter(tester, balanceField('Jo'), '45');
      await chooseYen(tester);
      for (final rate in ['', '0', 'many']) {
        await enter(tester, rateField(), rate);

        expect(
          find.descendant(
            of: startingBalanceRow('Jo'),
            matching: find.textContaining(RegExp(r'\d')),
          ),
          findsNothing,
        );
      }

      await tap(tester, 'Create');

      expect(find.text('Enter a rate above zero, such as 0.92.'), findsOne);
      expect(storage.groups, isEmpty);
    });

    testWidgets('asks before a new group is created with rounded balances', (
      tester,
    ) async {
      await startGroup(tester);
      await enter(tester, balanceField('Sam'), '5.01');
      await enter(tester, balanceField('Jo'), '5.01');
      await chooseYen(tester);
      await enter(tester, rateField(), '150');

      expectStartingBalances({
        'Alex': 'is owed 1,504',
        'Sam': 'owes 752',
        'Jo': 'owes 752',
      });

      await tap(tester, 'Create');

      expect(find.text(question), findsOne);
      expect(
        find.textContaining(
          'Every expense, repayment, and starting balance will be converted at '
          '1 USD = 150 JPY.',
        ),
        findsOne,
      );

      await tap(tester, 'Cancel');

      expect(storage.groups, isEmpty);

      await tap(tester, 'Create');
      await tap(tester, 'Convert');

      expect(saved().balanceByParticipantId, {1: 1504, 2: -752, 3: -752});
    });

    testWidgets('and then the old one brings back what was typed', (
      tester,
    ) async {
      await startGroup(tester);
      await enter(tester, balanceField('Jo'), '45');
      await chooseYen(tester);
      await enter(tester, rateField(), '150');
      await chooseCurrency(tester, searched: 'USD', name: 'US Dollar');

      expect(rateField(), findsNothing);
      expect(typed(tester, balanceField('Jo')), '45.00');
      expectStartingBalances({'Alex': 'is owed 45.00'});
    });

    testWidgets('needs no rate without amounts, which then follow it', (
      tester,
    ) async {
      await startGroup(tester);
      await enter(tester, balanceField('Jo'), '45');
      await enter(tester, balanceField('Jo'), '');
      await chooseYen(tester);

      expect(rateField(), findsNothing);
      expectStartingBalances({'Alex': '0', 'Jo': 'owes 0'});

      await enter(tester, balanceField('Jo'), '45');
      await chooseCurrency(tester, searched: 'USD', name: 'US Dollar');

      expect(find.text('1 JPY ='), findsOne);
      expectStartingBalances({'Jo': 'owes 45.00'});

      await tap(tester, 'Create');

      expect(saved().currency.code, 'USD');
      expect(saved().balanceByParticipantId, {1: 4500, 2: 0, 3: -4500});
    });

    testWidgets('needs no rate after the only debt is removed', (tester) async {
      await startGroup(tester);
      await enter(tester, balanceField('Jo'), '45');
      await chooseYen(tester);
      await tapOn(tester, find.byTooltip('Remove Jo'));

      expect(rateField(), findsNothing);
      expectStartingBalances({'Alex': '0', 'Sam': 'owes 0'});

      await tap(tester, 'Create');

      expect(saved().currency.code, 'JPY');
      expect(saved().balanceByParticipantId, {1: 0, 2: 0});
    });

    testWidgets('first goes to a debt without an amount', (tester) async {
      await startGroup(tester);
      await tap(tester, 'Who owes whom');
      await tap(tester, 'Add debt');
      await enter(tester, debtAmount(0), '10');
      await tap(tester, 'Add debt');
      await tapOn(tester, currencyField());

      expect(find.text('Enter the amount.'), findsOne);
      expect(hasFocus(tester, debtAmount(1)), isTrue);
    });

    for (final (action, act) in [
      ('the currency', (WidgetTester tester) => tapOn(tester, currencyField())),
      ('the view', (WidgetTester tester) => tap(tester, 'Who owes whom')),
    ]) {
      testWidgets('or $action first asks for the name of someone whose amount '
          'cannot be read', (tester) async {
        await startGroup(tester);
        await enter(tester, balanceField('Sam'), '1.2.3');
        await enter(tester, nameField(1), '');
        await act(tester);

        expect(find.text('Add a name.'), findsOne);
        expect(hasFocus(tester, nameField(1)), isTrue);
      });
    }

    testWidgets('converts a saved group, also what was typed just before', (
      tester,
    ) async {
      await openSettingsOf(
        tester,
        flat().addExpense(
          title: 'Hotel',
          date: CalendarDate(2026, 12, 25),
          contributions: const [Contribution(payerId: 2, amount: 3000)],
          sharedByIds: {1, 2, 3},
        ),
      );
      await enter(tester, balanceField('Sam'), '20');
      await chooseYen(tester);
      await enter(tester, rateField(), '150');

      expectStartingBalances({
        'Alex': 'is owed 9,000',
        'Sam': 'owes 3,000',
        'Jo': 'owes 6,000',
      });
      expect(find.text(r'$30.00 → ¥4,500'), findsOne);

      await tap(tester, 'Save');

      expect(saved().balanceByParticipantId, {1: 7500, 2: 0, 3: -7500});
    });
  });

  testWidgets('a screen reader also reads whose balance is calculated', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await startGroup(tester);
    await enter(tester, balanceField('Sam'), '10');

    Finder readName(String name) => find.descendant(
      of: startingBalanceRow(name),
      matching: find.bySemanticsLabel(RegExp('^$name')),
    );

    expect(readName('Alex'), findsOne);

    await tap(tester, 'Who owes whom');

    for (final name in ['Alex', 'Sam', 'Jo']) {
      expect(readName(name), findsOne);
    }

    semantics.dispose();
  });
}
