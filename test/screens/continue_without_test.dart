import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/domain/group_record.dart';

import 'expense_actions.dart';
import 'group_settings_actions.dart';
import 'memory_storage.dart';
import 'screen_actions.dart';
import 'starting_balances_actions.dart';

const question = 'Continue without Sam?';
const reason =
    'Sam has expenses, repayments, or a starting balance, so Sam can’t be '
    'removed from this group. You can continue in a new group without Sam.';

Group samPaid(Group group, int amount) => group.addExpense(
  title: 'Groceries',
  date: CalendarDate(2026, 12, 25),
  contributions: [Contribution(payerId: 2, amount: amount)],
  sharedByIds: {1, 2, 3},
);

Group flat() => samPaid(
  friends().rename('Flat').setStartingBalances({1: 5000, 2: -1000, 3: -4000}),
  3000,
);

/// Ignores the invisible characters that keep an amount in one line.
Finder sentenceAboutSharing(String sentence) => find.byWidgetPredicate(
  (widget) =>
      widget is Text &&
      widget.data?.replaceAll('\u2060', '').replaceAll('\u00a0', ' ') ==
          sentence,
);

void main() {
  late MemoryStorage storage;

  setUp(() => storage = MemoryStorage());

  Group saved(int id) => storage.groups.singleWhere((group) => group.id == id);

  Future<void> openSettingsOf(WidgetTester tester, Group group) async {
    await resize(tester, phone);
    storage.groups = [group];
    await openAppWith(tester, storage);
    await tap(tester, group.name);
    await openGroupSettings(tester);
  }

  Future<void> remove(WidgetTester tester, String name) =>
      tapOn(tester, find.byTooltip('Remove $name'));

  Future<void> continueWithoutSam(WidgetTester tester, Group group) async {
    await openSettingsOf(tester, group);
    await remove(tester, 'Sam');
    await tap(tester, 'Continue');
  }

  group('the question', () {
    testWidgets('explains what happens to the balance', (tester) async {
      await openSettingsOf(tester, flat());
      await remove(tester, 'Sam');

      for (final text in [
        question,
        reason,
        'You can change the balances before you create the new group.',
        'This group will be archived.',
      ]) {
        expect(find.text(text), findsOne);
      }
      expect(
        sentenceAboutSharing(
          r'Sam’s +$10.00 will be shared: Alex +$5.00, Jo +$5.00.',
        ),
        findsOne,
      );
      expect(hasFocus(tester, find.widgetWithText(TextButton, 'Cancel')), true);

      await tap(tester, 'Cancel');

      expect(find.text('Group settings'), findsOne);
      expect(find.byTooltip('Remove Sam'), findsOne);
      expect(storage.groups, hasLength(1));
      expect(saved(1).isArchived, isFalse);
    });

    testWidgets('keeps each amount in one piece', (tester) async {
      await openSettingsOf(tester, flat());
      await remove(tester, 'Sam');
      final sentence = tester
          .widget<Text>(find.textContaining('will be shared'))
          .data!;

      expect(
        sentence,
        contains('Alex\u00a0+\u2060\$5.00, Jo\u00a0+\u2060\$5.00'),
      );
    });

    testWidgets('does not mention sharing a zero balance', (tester) async {
      await openSettingsOf(
        tester,
        samPaid(
          friends().setStartingBalances({1: 1000, 2: -2000, 3: 1000}),
          3000,
        ),
      );
      await remove(tester, 'Sam');

      expect(find.text(question), findsOne);
      expect(find.textContaining('will be shared'), findsNothing);
      expect(find.textContaining('You can change the balances'), findsNothing);
      expect(find.text('This group will be archived.'), findsOne);
    });

    testWidgets('does not appear if nobody else would be left', (tester) async {
      await openSettingsOf(
        tester,
        Group.create(id: 1, name: 'Flat')
            .addParticipant('Sam')
            .addExpense(
              title: 'Rent',
              date: CalendarDate(2026, 12, 25),
              contributions: const [Contribution(payerId: 1, amount: 100)],
              sharedByIds: {1},
            ),
      );
      await remove(tester, 'Sam');

      expect(find.text(question), findsNothing);
      expect(find.text(cannotBeRemoved), findsOne);
    });

    testWidgets('waits until typed changes are saved or undone', (
      tester,
    ) async {
      await openSettingsOf(tester, flat());

      Color? colorOfRemove() => IconTheme.of(
        tester.element(
          find.descendant(
            of: find.byTooltip('Remove Sam'),
            matching: find.byType(Icon),
          ),
        ),
      ).color;
      final usualColor = colorOfRemove();
      await enter(tester, groupNameField(), 'House');

      expect(colorOfRemove(), isNot(usualColor));

      await remove(tester, 'Sam');

      expect(
        find.descendant(
          of: nameField(1),
          matching: find.text(saveChangesFirst),
        ),
        findsOne,
      );
      expect(find.text(question), findsNothing);

      await enter(tester, groupNameField(), 'Flat');

      expect(find.text(saveChangesFirst), findsNothing);
      expect(colorOfRemove(), usualColor);

      await remove(tester, 'Sam');

      expect(find.text(question), findsOne);
    });

    testWidgets('is not needed for someone who can just be removed', (
      tester,
    ) async {
      await openSettingsOf(tester, flat().addParticipant('Kim'));
      await tap(tester, 'Add participant');
      await enter(tester, nameField(4), 'Robin');
      await remove(tester, 'Robin');
      await enter(tester, groupNameField(), 'House');
      await remove(tester, 'Kim');
      await tap(tester, 'Save');

      expect(saved(1).participants.map((participant) => participant.name), [
        'Alex',
        'Sam',
        'Jo',
      ]);
    });
  });

  group('the archive note', () {
    Finder archiveNote() => find.widgetWithText(TextField, 'Archive note');

    testWidgets('is saved when the new group is created', (tester) async {
      await openSettingsOf(tester, flat());
      await remove(tester, 'Sam');
      await enter(tester, archiveNote(), ' Sam moved out ');
      await tap(tester, 'Continue');

      expect(saved(1).isArchived, isFalse);

      await tap(tester, 'Create');

      expect(saved(1).archiveNote, 'Sam moved out');
      expect(saved(2).archiveNote, isEmpty);
    });

    testWidgets('is the default if nothing is typed', (tester) async {
      await withClock(Clock.fixed(DateTime(2026, 12, 27)), () async {
        await openSettingsOf(tester, flat());
        await remove(tester, 'Sam');

        expect(typed(tester, archiveNote()), 'Archived on 27 December 2026');

        await tap(tester, 'Continue');
        await tap(tester, 'Create');
      });

      expect(saved(1).isArchived, isTrue);
      expect(saved(1).archiveNote, isEmpty);
    });
  });

  group('the new group', () {
    testWidgets('starts with the shared balances', (tester) async {
      await withClock(Clock.fixed(DateTime(2026, 12, 27)), () async {
        await continueWithoutSam(tester, flat());

        expect(find.text('New group'), findsOne);
        expect(typed(tester, groupNameField()), 'Flat');
        expect(hasFocus(tester, groupNameField()), isFalse);
        expectYou(tester, [true, false]);
        expectStartingBalances({'Alex': 'is owed 45.00', 'Jo': 'owes 45.00'});

        await tap(tester, 'Create');
      });

      expect(find.text(r'You are owed $45.00'), findsOne);
      expect(find.text('Add expense'), findsOne);
      expect(saved(2).name, 'Flat');
      expect(saved(2).balanceByParticipantId, {1: 4500, 3: -4500});
      expect(saved(2).youId, 1);
      expect(saved(1).archivedOn, CalendarDate(2026, 12, 27));
      expect(saved(1).balanceByParticipantId, flat().balanceByParticipantId);

      await tapOn(tester, find.byType(BackButton));

      expect(find.text('Groups').hitTestable(), findsOne);
      expectAbove(tester, r'+$45.00', 'Archived');
    });

    testWidgets('can have other balances', (tester) async {
      await continueWithoutSam(tester, flat());
      await enter(tester, balanceField('Jo'), '40');
      await tap(tester, 'Create');

      expect(saved(2).balanceByParticipantId, {1: 4000, 3: -4000});
    });

    testWidgets('has nobody as “You” if they left', (tester) async {
      await continueWithoutSam(tester, flat().chooseYou(2));

      expectYou(tester, [false, false]);
    });

    testWidgets('is not created if its form is closed', (tester) async {
      await continueWithoutSam(tester, flat());
      await press(tester, LogicalKeyboardKey.escape);

      expect(find.text(r'You are owed $40.00'), findsOne);
      expect(storage.groups, hasLength(1));
      expect(saved(1).isArchived, isFalse);

      await openGroupSettings(tester);
      await remove(tester, 'Sam');
      await tap(tester, 'Continue');
      await enter(tester, groupNameField(), 'House');
      await press(tester, LogicalKeyboardKey.escape);

      expect(find.text('Discard this group?'), findsOne);
    });

    testWidgets('and the old one stay as they were if saving fails', (
      tester,
    ) async {
      await continueWithoutSam(tester, flat());
      storage.isBroken = true;
      await tap(tester, 'Create');

      expect(find.text('The group wasn’t saved. Try again.'), findsOne);
      expect(storage.groups, hasLength(1));
      expect(saved(1).isArchived, isFalse);

      storage.isBroken = false;
      await tap(tester, 'Create');

      expect(storage.groups, hasLength(2));
      expect(saved(1).isArchived, isTrue);
    });

    testWidgets('is created once if Create is tapped twice', (tester) async {
      await continueWithoutSam(tester, flat());
      final saving = Completer<void>();
      storage.saveDelay = saving.future;
      await tester.tap(find.text('Create'));
      await tester.pump();
      await tester.tap(find.text('Create'), warnIfMissed: false);
      saving.complete();
      await tester.pumpAndSettle();

      expect(storage.groups, hasLength(2));
      expect(find.text(r'You are owed $45.00'), findsOne);
    });

    testWidgets('can have another currency', (tester) async {
      await continueWithoutSam(tester, flat());
      await chooseCurrency(tester, searched: 'JPY', name: 'Japanese Yen');
      await enter(tester, rateField(), '150');

      expectStartingBalances({'Alex': 'is owed 6,750', 'Jo': 'owes 6,750'});

      await tap(tester, 'Create');

      expect(saved(2).currency.code, 'JPY');
      expect(saved(2).balanceByParticipantId, {1: 6750, 3: -6750});
      expect(saved(1).currency.code, 'USD');
    });
  });

  group('removing one more person', () {
    Group fourPeople() => friends()
        .rename('Flat')
        .addParticipant('Kim')
        .setStartingBalances({1: 2101, 2: -100, 3: -1001, 4: -1000});

    testWidgets('shares their balance too, and the turns go on', (
      tester,
    ) async {
      await continueWithoutSam(tester, fourPeople());

      expectStartingBalances({
        'Alex': 'is owed 20.67',
        'Jo': 'owes 10.34',
        'Kim': 'owes 10.33',
      });

      await remove(tester, 'Jo');

      expectStartingBalances({'Alex': 'is owed 15.50', 'Kim': 'owes 15.50'});
    });

    testWidgets('gives a leftover to the next one', (tester) async {
      await continueWithoutSam(tester, fourPeople());
      await remove(tester, 'Kim');

      expectStartingBalances({'Alex': 'is owed 15.51', 'Jo': 'owes 15.51'});
    });

    testWidgets('works with debts', (tester) async {
      await continueWithoutSam(tester, fourPeople());
      await tap(tester, 'Who owes whom');
      expectDebts(tester, ['Jo owes Alex 10.34', 'Kim owes Alex 10.33']);

      await remove(tester, 'Jo');

      expectDebts(tester, ['Kim owes Alex 15.50']);
      expectStartingBalances({'Alex': 'is owed 15.50', 'Kim': 'owes 15.50'});
    });

    testWidgets('first goes to an amount that cannot be read', (tester) async {
      await continueWithoutSam(tester, fourPeople());
      await enter(tester, balanceField('Kim'), '1.2.3');
      await remove(tester, 'Jo');

      expect(hasFocus(tester, balanceField('Kim')), isTrue);
      expect(find.byTooltip('Remove Jo'), findsOne);
    });

    testWidgets('gives nothing to a row without a name', (tester) async {
      await continueWithoutSam(tester, fourPeople());
      await tap(tester, 'Add participant');
      await remove(tester, 'Jo');

      expectStartingBalances({'Alex': 'is owed 15.50', 'Kim': 'owes 15.50'});
    });

    testWidgets('shares nothing if they were added here', (tester) async {
      await continueWithoutSam(tester, flat());
      await tap(tester, 'Add participant');
      await enter(tester, nameField(2), 'Kim');
      await enter(tester, balanceField('Kim'), '10');

      expectStartingBalances({'Alex': 'is owed 55.00', 'Jo': 'owes 45.00'});

      await remove(tester, 'Kim');

      expectStartingBalances({'Alex': 'is owed 45.00', 'Jo': 'owes 45.00'});
    });
  });
}
