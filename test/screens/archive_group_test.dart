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
import 'repayment_actions.dart';
import 'screen_actions.dart';

Group flat() =>
    friends().rename('Flat').setStartingBalances({1: 5000, 2: -1000, 3: -4000});

const defaultNote = 'Archived on 27 December 2026';

Finder archiveNote() => find.widgetWithText(TextField, 'Archive note');

void main() {
  late MemoryStorage storage;

  setUp(() => storage = MemoryStorage());

  Group saved() => storage.groups.single;

  Future<void> openSettingsOf(WidgetTester tester, Group group) async {
    storage.groups = [group];
    await openAppWith(tester, storage);
    await tap(tester, group.name);
    await openGroupSettings(tester);
  }

  group('archiving', () {
    testWidgets('asks only for a note if nobody owes anything', (tester) async {
      await withClock(Clock.fixed(DateTime(2026, 12, 27)), () async {
        await openSettingsOf(tester, friends());
        await tap(tester, 'Archive group');

        expect(find.text('Archive “Road trip”?'), findsOne);
        expect(find.textContaining('debts'), findsNothing);
        expect(typed(tester, archiveNote()), defaultNote);
        expect(hasFocus(tester, archiveNote()), isFalse);

        await tap(tester, 'Archive');
      });

      expect(find.text('Group archived'), findsOne);
      expect(find.text('Group settings'), findsNothing);
      expect(saved().archivedOn, CalendarDate(2026, 12, 27));
      expect(saved().archiveNote, isEmpty);
    });

    for (final (what, text, note) in [
      ('a typed note', ' Sam moved out ', 'Sam moved out'),
      ('no note if the default is typed again', '$defaultNote ', ''),
    ]) {
      testWidgets('saves $what', (tester) async {
        await withClock(Clock.fixed(DateTime(2026, 12, 27)), () async {
          await openSettingsOf(tester, flat());
          await tap(tester, 'Archive group');
          await enter(tester, archiveNote(), 'Something else');
          await enter(tester, archiveNote(), text);
          await tap(tester, 'Archive');
        });

        expect(saved().isArchived, isTrue);
        expect(saved().archiveNote, note);
      });
    }

    testWidgets('does not happen if Escape closes the window', (tester) async {
      await openSettingsOf(tester, friends());
      await tap(tester, 'Archive group');
      await enter(tester, archiveNote(), 'Sam moved out');
      await press(tester, LogicalKeyboardKey.escape);

      expect(archiveNote(), findsNothing);
      expect(find.text('Group settings'), findsOne);
      expect(saved().isArchived, isFalse);
    });

    testWidgets('first shows who still owes money', (tester) async {
      await openSettingsOf(tester, flat().addParticipant('Kim'));
      await tap(tester, 'Archive group');

      expect(find.text('Archive “Flat”?'), findsOne);
      for (final (who, amount) in [
        ('Alex is owed', r'$50.00'),
        ('Sam owes', r'$10.00'),
        ('Jo owes', r'$40.00'),
      ]) {
        expect(
          find.descendant(
            of: find.ancestor(of: find.text(who), matching: find.byType(Row)),
            matching: find.text(amount),
          ),
          findsOne,
        );
      }
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('Kim'),
        ),
        findsNothing,
      );
      expect(hasFocus(tester, find.widgetWithText(TextButton, 'Cancel')), true);

      await tap(tester, 'Cancel');

      expect(saved().isArchived, isFalse);

      await tap(tester, 'Archive group');
      await tap(tester, 'Archive');

      expect(saved().isArchived, isTrue);
    });

    testWidgets('waits until typed changes are saved or undone', (
      tester,
    ) async {
      await openSettingsOf(tester, friends());
      await enter(tester, groupNameField(), 'House');
      await tap(tester, 'Archive group');

      expect(find.text(saveChangesFirst), findsOne);
      expect(saved().isArchived, isFalse);

      await enter(tester, groupNameField(), 'Road trip');

      expect(find.text(saveChangesFirst), findsNothing);

      await tap(tester, 'Archive group');
      await tap(tester, 'Archive');

      expect(saved().isArchived, isTrue);
    });

    testWidgets('leaves everything as it was if saving fails', (tester) async {
      await openSettingsOf(tester, friends());
      storage.isBroken = true;
      await tap(tester, 'Archive group');
      await tap(tester, 'Archive');

      expect(find.text('The group wasn’t saved. Try again.'), findsOne);
      expect(saved().isArchived, isFalse);

      storage.isBroken = false;
      await tap(tester, 'Archive group');
      await tap(tester, 'Archive');

      expect(saved().isArchived, isTrue);
    });

    testWidgets('happens once if it is tapped twice', (tester) async {
      await openSettingsOf(tester, friends());
      final saving = Completer<void>();
      storage.saveDelay = saving.future;
      await tap(tester, 'Archive group');
      await tap(tester, 'Archive');
      await tester.tap(find.text('Archive group'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('Archive “Road trip”?'), findsNothing);

      saving.complete();
      await tester.pumpAndSettle();

      expect(find.text('Group archived'), findsOne);
      expect(find.text('Archive “Road trip”?'), findsNothing);
      expect(saved().isArchived, isTrue);
    });
  });

  testWidgets('a group can still be deleted with unsaved changes', (
    tester,
  ) async {
    await openSettingsOf(tester, friends());
    await enter(tester, groupNameField(), 'House');
    await tap(tester, 'Delete group');
    await tap(tester, 'Delete');

    expect(storage.groups, isEmpty);
  });

  testWidgets('archived groups are below the others, without amounts', (
    tester,
  ) async {
    final date = CalendarDate(2026, 12, 27);
    Group named(int id, String name) => Group(
      id: id,
      name: name,
      currency: flat().currency,
      youId: 1,
      participants: flat().participants,
    );
    storage.groups = [
      named(4, 'Camping').archive(on: date),
      named(3, 'Office'),
      named(2, 'Skiing').archive(on: date),
      named(1, 'House'),
    ];
    await openAppWith(tester, storage);

    for (final (upper, lower) in [
      ('Office', 'House'),
      ('House', 'Archived'),
      ('Archived', 'Camping'),
      ('Camping', 'Skiing'),
    ]) {
      expectAbove(tester, upper, lower);
    }
    expect(find.text(r'+$50.00'), findsNWidgets(2));

    storage.groups = [named(1, 'House')];
    await openAppWith(tester, storage);

    expect(find.text('Archived'), findsNothing);
  });

  group('a record of an archived group', () {
    Group withRecords() => friends()
        .rename('Flat')
        .addExpense(
          title: 'Hotel',
          date: CalendarDate(2026, 12, 25),
          note: 'Two nights',
          contributions: const [Contribution(payerId: 2, amount: 9000)],
          sharedByIds: {1, 2},
        )
        .addRepayment(
          fromId: 1,
          toId: 2,
          amount: 9900,
          date: CalendarDate(2026, 12, 25),
          note: 'Cash',
        )
        .archive(on: CalendarDate(2026, 12, 27));

    Future<void> openRecords(WidgetTester tester, [Size size = phone]) async {
      await resize(tester, size);
      storage.groups = [withRecords()];
      await openAppWith(tester, storage);
      await tap(tester, 'Flat');
      await tap(tester, 'Records');
    }

    Future<void> tryToType(WidgetTester tester, Finder field) async {
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(hasFocus(tester, field), isFalse);
    }

    testWidgets('shows an expense that cannot be changed', (tester) async {
      await openRecords(tester);
      await tapOn(tester, recordTile('Hotel'));

      expect(find.text('Expense'), findsOne);
      expect(total('90.00'), findsOne);
      expect(typed(tester, titleField()), 'Hotel');
      expect(typed(tester, noteField()), 'Two nights');
      expect(typed(tester, paidField('Sam')), '90');
      expectShares({'You': r'$45.00', 'Sam': r'$45.00', 'Jo': null});
      for (final text in [
        'Save',
        'Delete expense',
        'Clear',
        'Select everyone',
      ]) {
        expect(find.text(text), findsNothing);
      }

      await tryToType(tester, titleField());
      await tester.tap(sharedByRow('Jo'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expectShares({'Jo': null});

      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(recordTile('Hotel'), findsOne);
    });

    testWidgets('shows a repayment that cannot be changed', (tester) async {
      await openRecords(tester);
      await tapOn(tester, recordTile('You repaid Sam'));

      expect(find.text('Repayment'), findsOne);
      for (final (label, name) in [('From', 'You'), ('To', 'Sam')]) {
        expect(
          find.descendant(
            of: participantField(label),
            matching: find.text(name),
          ),
          findsOne,
        );
      }
      expect(typed(tester, repaymentAmount()), '99');
      expect(typed(tester, noteField()), 'Cash');
      expect(find.text('Save'), findsNothing);
      expect(find.text('Delete repayment'), findsNothing);
      expect(find.byTooltip('Switch From and To'), findsNothing);

      await tryToType(tester, repaymentAmount());
    });

    testWidgets('scrolls and closes with the keyboard', (tester) async {
      await openRecords(tester, const Size(400, 400));
      await tapOn(tester, recordTile('Hotel'));
      final before = tester.getTopLeft(noteField()).dy;
      await press(tester, LogicalKeyboardKey.arrowDown);

      expect(tester.getTopLeft(noteField()).dy, lessThan(before));

      await press(tester, LogicalKeyboardKey.escape);

      expect(recordTile('Hotel'), findsOne);
    });

    testWidgets('cannot be moved', (tester) async {
      await openRecords(tester);

      expect(find.byIcon(Icons.drag_indicator), findsNothing);

      final order = withRecords().recordsNewestFirst.map((record) => record.id);
      await tabTo(tester, recordTile('You repaid Sam'));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);

      expect(saved().recordsNewestFirst.map((record) => record.id), order);
      expectAbove(tester, 'You repaid Sam', 'Hotel');
    });
  });

  group('an archived group', () {
    Group archivedFlat() => friends()
        .rename('Flat')
        .setStartingBalances({1: 2000, 2: -2000, 3: 0})
        .addExpense(
          title: 'Hotel',
          date: CalendarDate(2026, 12, 25),
          contributions: const [
            Contribution(payerId: 1, amount: 7000),
            Contribution(payerId: 2, amount: 5000),
          ],
          sharedByIds: {1, 2, 3},
        )
        .archive(on: CalendarDate(2026, 12, 27));

    Finder balanceTile(String name) =>
        find.ancestor(of: find.text(name), matching: find.byType(ListTile));

    Finder inTile(String name, String text) =>
        find.descendant(of: balanceTile(name), matching: find.text(text));

    Future<void> openArchived(
      WidgetTester tester, {
      Group? group,
      Size size = phone,
    }) async {
      await resize(tester, size);
      storage.groups = [
        Group.create(id: 5, name: 'Office'),
        group ?? archivedFlat(),
      ];
      await openAppWith(tester, storage);
      await tap(tester, 'Flat');
    }

    Group savedFlat() => storage.groups.singleWhere((group) => group.id == 1);

    Future<void> goBack(WidgetTester tester) async {
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }

    Future<void> pressEnter(WidgetTester tester) async {
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    for (final (name, size) in [('phone', phone), ('wide', wideWindow)]) {
      testWidgets('shows its balances but adds nothing ($name)', (
        tester,
      ) async {
        await openArchived(tester, size: size);

        expect(find.text(defaultNote), findsOne);
        for (final (name, balance) in [
          ('You', r'+$50.00'),
          ('Sam', r'−$10.00'),
          ('Jo', r'−$40.00'),
        ]) {
          expect(inTile(name, balance), findsOne);
        }
        expect(inTile('You', 'Alex'), findsOne);
        expect(inTile('You', r'Started at +$20.00'), findsOne);
        expect(inTile('Sam', r'Started at −$20.00'), findsOne);
        expect(find.textContaining('Started at'), findsNWidgets(2));
        for (final text in [
          'Add expense',
          'To settle up',
          'Record repayment',
          'Currency',
          r'You are owed $50.00',
        ]) {
          expect(find.text(text), findsNothing);
        }
        expect(find.byTooltip('Group settings'), findsNothing);
      });
    }

    testWidgets('an ordinary group does not show how it started', (
      tester,
    ) async {
      await openArchived(tester, group: archivedFlat().unarchive());

      expect(find.textContaining('Started at'), findsNothing);
      expect(find.text(defaultNote), findsNothing);
    });

    testWidgets('has a note that Enter saves', (tester) async {
      await openArchived(tester);
      await tap(tester, defaultNote);

      expect(typed(tester, archiveNote()), defaultNote);
      expect(hasFocus(tester, archiveNote()), isTrue);

      await enter(tester, archiveNote(), '  Sam moved out ');
      await pressEnter(tester);

      expect(archiveNote(), findsNothing);
      expect(find.text('Sam moved out'), findsOne);
      expect(hasFocus(tester, balanceTile('Sam moved out')), isTrue);
      expect(savedFlat().archiveNote, 'Sam moved out');
    });

    testWidgets('has a note that Escape leaves alone', (tester) async {
      await openArchived(tester);
      await tap(tester, defaultNote);
      await enter(tester, archiveNote(), 'Sam moved out');
      await press(tester, LogicalKeyboardKey.escape);

      expect(archiveNote(), findsNothing);
      expect(find.text(defaultNote), findsOne);
      expect(savedFlat().archiveNote, isEmpty);

      await tap(tester, defaultNote);

      expect(typed(tester, archiveNote()), defaultNote);

      await enter(tester, archiveNote(), 'Sam moved out');
      await tap(tester, 'Cancel');

      expect(find.text(defaultNote), findsOne);
      expect(savedFlat().archiveNote, isEmpty);
    });

    testWidgets('never saves its default note', (tester) async {
      await openArchived(tester);
      storage.isBroken = true;
      await tap(tester, defaultNote);
      await tap(tester, 'Save');

      expect(archiveNote(), findsNothing);

      storage.isBroken = false;
      await tap(tester, defaultNote);
      await enter(tester, archiveNote(), 'Sam moved out');
      await tap(tester, 'Save');
      await tap(tester, 'Sam moved out');
      await enter(tester, archiveNote(), ' ');
      await tap(tester, 'Save');

      expect(find.text(defaultNote), findsOne);
      expect(savedFlat().archiveNote, isEmpty);
    });

    testWidgets('keeps a typed note in the other tab and when resized', (
      tester,
    ) async {
      await openArchived(tester);
      await tap(tester, defaultNote);
      await enter(tester, archiveNote(), 'Sam moved out');
      await tap(tester, 'Records');
      await tapOn(tester, recordTile('Hotel'));
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tap(tester, 'Balances');

      expect(typed(tester, archiveNote()), 'Sam moved out');

      await resize(tester, wideWindow);

      expect(typed(tester, archiveNote()), 'Sam moved out');

      await tapOn(tester, recordTile('Hotel'));

      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.text('Expense'), findsOne);
    });

    for (final (way, leave) in [
      ('the back button', goBack),
      (
        'Escape',
        (WidgetTester tester) async {
          FocusManager.instance.primaryFocus!.unfocus();
          await tester.pumpAndSettle();
          await press(tester, LogicalKeyboardKey.escape);
        },
      ),
    ]) {
      testWidgets('asks before $way loses a typed note', (tester) async {
        await openArchived(tester);
        await tap(tester, defaultNote);
        await enter(tester, archiveNote(), 'Sam moved out');
        await leave(tester);

        expect(find.text('Discard your changes?'), findsOne);

        await tap(tester, 'Keep editing');

        expect(typed(tester, archiveNote()), 'Sam moved out');

        await leave(tester);
        await tap(tester, 'Discard');

        expect(find.text('Groups').hitTestable(), findsOne);
        expect(savedFlat().archiveNote, isEmpty);
      });
    }

    testWidgets('closes at once if the note is unchanged', (tester) async {
      await openArchived(tester);
      await tap(tester, defaultNote);
      await goBack(tester);

      expect(find.text('Groups').hitTestable(), findsOne);
    });

    testWidgets('keeps the typed note if saving fails', (tester) async {
      await openArchived(tester);
      await tap(tester, defaultNote);
      await enter(tester, archiveNote(), 'Sam moved out');
      storage.isBroken = true;
      await pressEnter(tester);

      expect(find.text('The group wasn’t saved. Try again.'), findsOne);
      expect(typed(tester, archiveNote()), 'Sam moved out');

      await enter(tester, archiveNote(), 'Sam left');

      expect(find.text('The group wasn’t saved. Try again.'), findsNothing);

      await pressEnter(tester);
      await press(tester, LogicalKeyboardKey.escape);
      await tap(tester, defaultNote);

      expect(find.text('The group wasn’t saved. Try again.'), findsNothing);

      storage.isBroken = false;
      await enter(tester, archiveNote(), 'Sam moved out');
      await pressEnter(tester);

      expect(savedFlat().archiveNote, 'Sam moved out');
    });

    testWidgets('can be unarchived', (tester) async {
      await openArchived(tester);
      storage.isBroken = true;
      await tap(tester, 'Unarchive');

      expect(find.text('The group wasn’t saved. Try again.'), findsOne);
      expect(savedFlat().isArchived, isTrue);

      storage.isBroken = false;
      await tap(tester, defaultNote);
      await enter(tester, archiveNote(), 'Sam moved out');
      await tap(tester, 'Unarchive');

      expect(savedFlat().isArchived, isFalse);
      expect(find.text('Add expense'), findsOne);
      expect(find.byTooltip('Group settings'), findsOne);

      await goBack(tester);

      expect(find.text('Archived'), findsNothing);
      expect(find.text(r'+$50.00').hitTestable(), findsOne);
    });

    testWidgets('can be deleted after a question', (tester) async {
      await openArchived(tester);
      await tap(tester, 'Delete group');

      expect(find.text('Delete “Flat”?'), findsOne);
      expect(
        find.text('1 expense will be deleted too. This can’t be undone.'),
        findsOne,
      );

      await tap(tester, 'Cancel');

      expect(savedFlat().isArchived, isTrue);

      storage.isBroken = true;
      await tap(tester, 'Delete group');
      await tap(tester, 'Delete');

      expect(find.text('The group wasn’t deleted. Try again.'), findsOne);

      storage.isBroken = false;
      await tap(tester, 'Delete group');
      await tap(tester, 'Delete');

      expect(find.text('Group deleted'), findsOne);
      expect(find.text('Groups').hitTestable(), findsOne);
      expect(storage.groups.single.name, 'Office');
    });
  });
}
