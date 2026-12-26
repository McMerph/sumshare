import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/expense.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/screens/records_view.dart';

import 'expense_actions.dart';
import 'memory_storage.dart';
import 'screen_actions.dart';

final today = CalendarDate(2026, 12, 25);
final yesterday = CalendarDate(2026, 12, 24);

extension on Group {
  Group spend(
    String title,
    int amount, {
    CalendarDate? date,
    String note = '',
    Set<int> sharedByIds = const {1, 2, 3},
  }) => this.addExpense(
    title: title,
    date: date ?? today,
    note: note,
    contributions: [Contribution(payerId: 1, amount: amount)],
    sharedByIds: sharedByIds,
  );
}

Finder expenseTile(String title) => find.descendant(
  of: find.byType(RecordsView),
  matching: find.widgetWithText(ListTile, title),
);

void main() {
  late MemoryStorage storage;

  setUp(() => storage = MemoryStorage());

  void testOnChristmas(
    String description,
    Future<void> Function(WidgetTester tester) test,
  ) => testWidgets(
    description,
    (tester) =>
        withClock(Clock.fixed(DateTime(2026, 12, 25, 12)), () => test(tester)),
  );

  Future<void> openGroup(
    WidgetTester tester,
    Group group, {
    Size size = wideWindow,
  }) async {
    storage.groups = [group];
    await resize(tester, size);
    await openAppWith(tester, storage);
    await tap(tester, 'Road trip');
    if (size == phone) await tap(tester, 'Records');
  }

  Future<void> pressWithAlt(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await press(tester, key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
  }

  Expense saved(String title) => storage.groups.single.expenses.firstWhere(
    (expense) => expense.title == title,
  );

  group('editing an expense', () {
    testOnChristmas('corrects the balances', (tester) async {
      await openGroup(tester, friends().spend('Hotel', 900));

      expectBalances({'You': r'+$6.00', 'Sam': r'−$3.00', 'Jo': r'−$3.00'});

      await tapOn(tester, expenseTile('Hotel'));

      expect(find.text('Edit expense'), findsOne);

      await enter(tester, paidField('You'), '90');
      await tap(tester, 'Save');

      expect(find.text('Expense saved'), findsOne);
      expect(find.text('Edit expense'), findsNothing);
      expectBalances({'You': r'+$60.00', 'Sam': r'−$30.00', 'Jo': r'−$30.00'});
      expect(storage.groups.single.expenses, hasLength(1));
    });

    testOnChristmas('starts with everything that was saved', (tester) async {
      await openGroup(
        tester,
        friends().addExpense(
          title: 'Hotel',
          date: yesterday,
          note: 'Two nights',
          contributions: const [Contribution(payerId: 2, amount: 9050)],
          sharedByIds: {1, 2},
        ),
      );
      await tapOn(tester, expenseTile('Hotel'));

      expect(total('90.50'), findsOne);
      expect(typed(tester, paidField('You')), '');
      expect(typed(tester, paidField('Sam')), '90.50');
      expect(typed(tester, paidField('Jo')), '');
      expect(typed(tester, titleField()), 'Hotel');
      expect(typed(tester, noteField()), 'Two nights');
      expect(find.widgetWithText(TextButton, 'Yesterday'), findsOne);
      expectShares({'You': r'$45.25', 'Sam': r'$45.25', 'Jo': null});
    });

    testOnChristmas('shows what each of several payers paid', (tester) async {
      await openGroup(
        tester,
        friends().addExpense(
          title: 'Hotel',
          date: today,
          contributions: const [
            Contribution(payerId: 1, amount: 6000),
            Contribution(payerId: 2, amount: 3000),
          ],
          sharedByIds: {1, 2, 3},
        ),
      );
      await tapOn(tester, expenseTile('Hotel'));

      expect(typed(tester, paidField('You')), '60');
      expect(typed(tester, paidField('Sam')), '30');
      expect(typed(tester, paidField('Jo')), '');
      expect(total('90.00'), findsOne);
    });

    testOnChristmas('keeps the saved shares when the title, note, or date '
        'changes', (tester) async {
      await openGroup(
        tester,
        friends().spend('Breakfast', 1000).spend('Lunch', 1000),
      );
      await tapOn(tester, expenseTile('Breakfast'));
      await enter(tester, titleField(), 'Brunch');
      await enter(tester, noteField(), 'By the harbour');
      await tapOn(tester, find.widgetWithText(TextButton, 'Today'));
      await tap(tester, '24');
      await tap(tester, 'OK');

      expectShares({'You': r'$3.34', 'Sam': r'$3.33', 'Jo': r'$3.33'});
      expect(
        find.text(
          r'$10.00 can’t be split evenly between 3 people, so your share is '
          r'$0.01 more. Everyone takes turns, and Jo is next.',
        ),
        findsOne,
      );

      await tap(tester, 'Save');

      expect(saved('Brunch').note, 'By the harbour');
      expect(saved('Brunch').date, yesterday);
      expect(saved('Brunch').shareByParticipantId, {1: 334, 2: 333, 3: 333});
      expectAbove(tester, 'Lunch', 'Yesterday');
      expectAbove(tester, 'Yesterday', 'Brunch');
    });

    testOnChristmas('says when it was not saved', (tester) async {
      await openGroup(tester, friends().spend('Hotel', 900));
      await tapOn(tester, expenseTile('Hotel'));
      await enter(tester, paidField('You'), '90');
      storage.isBroken = true;
      await tap(tester, 'Save');

      expect(find.text('The expense wasn’t saved. Try again.'), findsOne);
      expect(typed(tester, paidField('You')), '90');
      expect(saved('Hotel').total, 900);
    });
  });

  group('tapping the total opens the keyboard', () {
    testOnChristmas('in the row of the first person who paid', (tester) async {
      await openGroup(
        tester,
        friends().addExpense(
          title: 'Hotel',
          date: today,
          contributions: const [
            Contribution(payerId: 2, amount: 6000),
            Contribution(payerId: 3, amount: 3000),
          ],
          sharedByIds: {1, 2, 3},
        ),
        size: phone,
      );
      await tapOn(tester, expenseTile('Hotel'));

      expect(tester.testTextInput.isVisible, isFalse);

      await tapOn(tester, total('90.00'));
      tester.testTextInput.enterText('70');
      await tester.pump();

      expect(tester.testTextInput.isVisible, isTrue);
      expect(typed(tester, paidField('Sam')), '70');
      expect(total('100.00'), findsOne);
    });

    testOnChristmas('in your row if nobody has paid yet', (tester) async {
      await openGroup(tester, friends(), size: phone);
      await tap(tester, 'Add expense');
      await tapOn(tester, titleField());
      await tapOn(tester, total('0.00'));
      tester.testTextInput.enterText('90');
      await tester.pump();

      expect(typed(tester, paidField('You')), '90');
    });

    testOnChristmas('again after it was hidden', (tester) async {
      await openGroup(tester, friends().spend('Hotel', 900), size: phone);
      await tapOn(tester, expenseTile('Hotel'));
      await tapOn(tester, total('9.00'));
      tester.testTextInput.hide();

      expect(tester.testTextInput.isVisible, isFalse);

      await tapOn(tester, total('9.00'));

      expect(tester.testTextInput.isVisible, isTrue);
    });
  });

  group('the keyboard is hidden', () {
    Future<void> startTyping(WidgetTester tester, Size size) async {
      await openGroup(tester, friends().spend('Hotel', 900), size: size);
      await tapOn(tester, expenseTile('Hotel'));
      await tester.tap(paidField('You'));
      await tester.pumpAndSettle();

      expect(tester.testTextInput.isVisible, isTrue);
    }

    final waysToHide = <String, Future<void> Function(WidgetTester tester)>{
      'dragging the form': (tester) =>
          tester.drag(find.text('Paid by'), const Offset(0, -60)),
      'tapping an empty place': (tester) => tester.tap(find.text('Paid by')),
    };
    for (final MapEntry(key: way, value: hide) in waysToHide.entries) {
      for (final size in [phone, wideWindow]) {
        testOnChristmas('by $way, and Escape still closes the form, $size', (
          tester,
        ) async {
          await startTyping(tester, size);
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pump();
          await hide(tester);
          await tester.pumpAndSettle();

          expect(tester.testTextInput.isVisible, isFalse);
          expect(find.text('Edit expense'), findsOne);

          await hide(tester);
          await tester.pumpAndSettle();
          await press(tester, LogicalKeyboardKey.escape);

          expect(find.text('Edit expense'), findsNothing);
        });
      }
    }
  });

  group('the keyboard', () {
    const tablet = Size(1366, 1024);

    testOnChristmas('is hidden by tapping beside the form', (tester) async {
      await openGroup(tester, friends().spend('Hotel', 900), size: tablet);
      await tapOn(tester, expenseTile('Hotel'));
      await tester.tap(paidField('You'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(1350, 500));
      await tester.pumpAndSettle();

      expect(tester.testTextInput.isVisible, isFalse);
    });

    testOnChristmas('is hidden by dragging a form that fits the screen', (
      tester,
    ) async {
      await openGroup(tester, friends().spend('Hotel', 900), size: tablet);
      await tapOn(tester, expenseTile('Hotel'));
      await tester.tap(paidField('You'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Paid by'), const Offset(0, 60));
      await tester.pumpAndSettle();

      expect(tester.testTextInput.isVisible, isFalse);
    });

    testOnChristmas('stays while a long title is dragged sideways', (
      tester,
    ) async {
      await openGroup(tester, friends().spend('Hotel ' * 20, 900), size: phone);
      await tapOn(tester, expenseTile(('Hotel ' * 20).trim()));
      await tester.tap(titleField());
      await tester.pumpAndSettle();
      await tester.drag(titleField(), const Offset(-100, 0));
      await tester.pumpAndSettle();

      expect(tester.testTextInput.isVisible, isTrue);
    });

    testOnChristmas('stays hidden when the phone is turned', (tester) async {
      await openGroup(tester, friends(), size: phone);
      await tap(tester, 'Add expense');
      await enter(tester, paidField('Sam'), '90');
      await tester.tap(find.text('Paid by'));
      await tester.pumpAndSettle();
      await resize(tester, phone.flipped);

      expect(tester.testTextInput.isVisible, isFalse);
    });
  });

  group('closing an expense', () {
    testOnChristmas('does not ask if nothing changed', (tester) async {
      await openGroup(tester, friends().spend('Hotel', 9050));
      await tapOn(tester, expenseTile('Hotel'));
      await tapOn(tester, find.byType(CloseButton));

      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.text('Edit expense'), findsNothing);
    });

    testOnChristmas('asks before losing a change', (tester) async {
      await openGroup(tester, friends().spend('Hotel', 9000));
      await tapOn(tester, expenseTile('Hotel'));
      await enter(tester, titleField(), 'Hostel');
      await tapOn(tester, find.byType(CloseButton));

      expect(find.text('Discard your changes?'), findsOne);

      await tap(tester, 'Keep editing');

      expect(typed(tester, titleField()), 'Hostel');

      await tapOn(tester, find.byType(CloseButton));
      await tap(tester, 'Discard');

      expect(find.text('Edit expense'), findsNothing);
      expect(saved('Hotel').total, 9000);
    });
  });

  group('choosing another expense in a wide window', () {
    testOnChristmas('opens it and marks it in the list', (tester) async {
      await openGroup(
        tester,
        friends().spend('Hotel', 9000).spend('Fuel', 3000),
      );
      bool isMarked(String title) =>
          tester.widget<ListTile>(expenseTile(title)).selected;
      await tapOn(tester, expenseTile('Hotel'));

      expect((isMarked('Hotel'), isMarked('Fuel')), (true, false));

      await tapOn(tester, expenseTile('Fuel'));

      expect(typed(tester, titleField()), 'Fuel');
      expect((isMarked('Hotel'), isMarked('Fuel')), (false, true));

      await tapOn(tester, find.byType(CloseButton));

      expect(find.text('Edit expense'), findsNothing);
      expect((isMarked('Hotel'), isMarked('Fuel')), (false, false));
    });

    testOnChristmas('asks before losing a change', (tester) async {
      await openGroup(
        tester,
        friends().spend('Hotel', 9000).spend('Fuel', 3000),
      );
      await tapOn(tester, expenseTile('Hotel'));
      await enter(tester, titleField(), 'Hostel');
      await tapOn(tester, expenseTile('Fuel'));

      expect(find.text('Discard your changes?'), findsOne);

      await tap(tester, 'Keep editing');

      expect(typed(tester, titleField()), 'Hostel');
    });

    testOnChristmas('keeps the form if it is the same one', (tester) async {
      await openGroup(tester, friends().spend('Hotel', 9000));
      await tapOn(tester, expenseTile('Hotel'));
      await enter(tester, titleField(), 'Hostel');
      await tapOn(tester, expenseTile('Hotel'));

      expect(find.text('Discard your changes?'), findsNothing);
      expect(typed(tester, titleField()), 'Hostel');
    });
  });

  group('deleting an expense', () {
    Future<void> askToDelete(WidgetTester tester, String title) async {
      await tapOn(tester, expenseTile(title));
      await tap(tester, 'Delete expense');
    }

    testOnChristmas('names it and its amount first, then changes the '
        'balances', (tester) async {
      await openGroup(
        tester,
        friends().spend('Hotel', 9000).spend('Fuel', 3000),
      );
      await askToDelete(tester, 'Hotel');

      expect(find.text('Delete “Hotel”?'), findsOne);
      expect(
        find.text(
          r'$90.00 will no longer count in anyone’s balance. '
          'This can’t be undone.',
        ),
        findsOne,
      );

      await tap(tester, 'Delete');

      expect(find.text('Expense deleted'), findsOne);
      expect(find.text('Edit expense'), findsNothing);
      expect(expenseTile('Hotel'), findsNothing);
      expectBalances({'You': r'+$20.00', 'Sam': r'−$10.00', 'Jo': r'−$10.00'});
      expect(storage.groups.single.expenses.single.title, 'Fuel');
    });

    testOnChristmas('changes nothing when cancelled', (tester) async {
      await openGroup(tester, friends().spend('Hotel', 9000));
      await tapOn(tester, expenseTile('Hotel'));
      await enter(tester, noteField(), 'Two nights');
      await tap(tester, 'Delete expense');
      await tap(tester, 'Cancel');

      expect(typed(tester, noteField()), 'Two nights');
      expect(saved('Hotel').total, 9000);
    });

    testOnChristmas('names what was saved, not what was just typed', (
      tester,
    ) async {
      await openGroup(tester, friends().spend('Hotel', 9000));
      await tapOn(tester, expenseTile('Hotel'));
      await enter(tester, titleField(), 'Hostel');
      await enter(tester, paidField('You'), '5');
      await tap(tester, 'Delete expense');

      expect(find.text('Delete “Hotel”?'), findsOne);
      expect(find.textContaining(r'$90.00 will no longer'), findsOne);

      await tap(tester, 'Delete');

      expect(find.text('Edit expense'), findsNothing);
      expect(storage.groups.single.expenses, isEmpty);
    });

    testOnChristmas('says when it failed', (tester) async {
      await openGroup(tester, friends().spend('Hotel', 9000));
      await askToDelete(tester, 'Hotel');
      storage.isBroken = true;
      await tap(tester, 'Delete');

      expect(
        find.text('The expense wasn’t deleted. Try again.').hitTestable(),
        findsOne,
      );
      expect(find.text('Expense deleted'), findsNothing);
      expect(expenseTile('Hotel'), findsOne);
    });

    testOnChristmas('still works if the device turns dark meanwhile', (
      tester,
    ) async {
      await openGroup(tester, friends().spend('Hotel', 9000));
      await askToDelete(tester, 'Hotel');
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);

      await tester.pumpAndSettle();

      expect(find.text('Hotel'), findsNothing);
    });

    testOnChristmas('is not offered for a new one', (tester) async {
      await openGroup(tester, friends());
      await tap(tester, 'Add expense');

      expect(find.text('Delete expense'), findsNothing);
    });
  });

  group('the order within a day', () {
    Finder handle(String title) => find.descendant(
      of: expenseTile(title),
      matching: find.byIcon(Icons.drag_indicator),
    );

    Future<TestGesture> startDragging(WidgetTester tester, String title) async {
      final gesture = await tester.startGesture(
        tester.getCenter(handle(title)),
      );
      addTearDown(gesture.removePointer);
      await tester.pump(const Duration(milliseconds: 100));
      return gesture;
    }

    Future<void> dragBy(
      WidgetTester tester,
      TestGesture gesture,
      double distance,
    ) async {
      for (var step = 0; step < 10; step++) {
        await gesture.moveBy(Offset(0, distance / 10));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pump(const Duration(milliseconds: 300));
    }

    Future<void> dragAndDrop(
      WidgetTester tester,
      String title,
      double distance,
    ) async {
      final gesture = await startDragging(tester, title);
      await dragBy(tester, gesture, distance);
      await gesture.up();
      await tester.pumpAndSettle();
    }

    double top(WidgetTester tester, String title) =>
        tester.getTopLeft(expenseTile(title)).dy;

    List<String> savedOrder() => [
      for (final expense in storage.groups.single.expensesNewestFirst)
        expense.title,
    ];

    Group threeDays() => friends()
        .spend('Hotel', 9000, date: yesterday)
        .spend('Fuel', 3000, date: yesterday)
        .spend('Breakfast', 1000)
        .spend('Dinner', 1000)
        .spend('Flight', 6000, date: CalendarDate(2026, 12, 20));

    for (final size in [phone, wideWindow]) {
      testOnChristmas('changes by dragging, $size', (tester) async {
        final group = threeDays();
        await openGroup(tester, group, size: size);
        await dragAndDrop(tester, 'Breakfast', -80);

        expectAbove(tester, 'Breakfast', 'Dinner');
        expect(savedOrder(), [
          'Breakfast',
          'Dinner',
          'Fuel',
          'Hotel',
          'Flight',
        ]);
        expect(
          storage.groups.single.balanceByParticipantId,
          group.balanceByParticipantId,
        );
        expect(find.text('Edit expense'), findsNothing);
      });
    }

    testOnChristmas('makes the others in that day slide out of the way', (
      tester,
    ) async {
      await openGroup(tester, threeDays());
      final (dinner, fuel) = (top(tester, 'Dinner'), top(tester, 'Fuel'));
      final gesture = await startDragging(tester, 'Breakfast');
      await dragBy(tester, gesture, -80);

      expect(top(tester, 'Dinner'), greaterThan(dinner + 40));
      expect(top(tester, 'Fuel'), fuel);

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testOnChristmas('never lets an expense leave its day', (tester) async {
      await openGroup(tester, threeDays());
      final (fuel, hotel) = (top(tester, 'Fuel'), top(tester, 'Hotel'));
      final gesture = await startDragging(tester, 'Dinner');
      await dragBy(tester, gesture, 400);

      expect(top(tester, 'Fuel'), fuel);
      expect(top(tester, 'Hotel'), hotel);
      expectAbove(tester, 'Dinner', 'Yesterday');

      await gesture.up();
      await tester.pumpAndSettle();

      expect(savedOrder(), ['Breakfast', 'Dinner', 'Fuel', 'Hotel', 'Flight']);
      expect(saved('Dinner').date, today);
    });

    testOnChristmas('cannot change if the day has only one expense', (
      tester,
    ) async {
      await openGroup(tester, threeDays());

      expect(handle('Flight'), findsNothing);
      expect(handle('Fuel'), findsOne);
    });

    Group longDay() {
      var group = friends();
      for (var number = 1; number <= 30; number++) {
        group = group.spend('Old $number', 300, date: yesterday);
      }
      for (var number = 1; number <= 30; number++) {
        group = group.spend('New $number', 300);
      }
      return group;
    }

    testOnChristmas('can be dragged past the edge of the screen, but the list '
        'stops at the end of the day', (tester) async {
      await openGroup(tester, longDay());
      final gesture = await startDragging(tester, 'New 30');
      await dragBy(tester, gesture, 900);
      for (var frames = 0; frames < 600; frames++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      final list = tester.getRect(find.byType(RecordsView));
      expect(
        tester.getRect(expenseTile('New 1')).bottom,
        inInclusiveRange(list.top, list.bottom),
      );
      expect(find.text('Old 25'), findsNothing);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(savedOrder()[29], 'New 30');
      expect(savedOrder()[28], 'New 1');
      expect(savedOrder()[30], 'Old 30');
    });

    testOnChristmas(
      'stays where it is if the mouse wheel turns during a drag',
      (tester) async {
        await openGroup(tester, longDay());
        final list = tester.getCenter(find.byType(RecordsView));
        final gesture = await startDragging(tester, 'New 29');
        await dragBy(tester, gesture, 80);
        for (var turns = 0; turns < 30; turns++) {
          await tester.sendEventToBinding(
            PointerScrollEvent(
              position: list,
              scrollDelta: const Offset(0, 200),
            ),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(savedOrder().take(3), ['New 30', 'New 28', 'New 29']);
      },
    );

    testOnChristmas('appears before it is saved', (tester) async {
      final saving = Completer<void>();
      await openGroup(tester, threeDays());
      storage.saveDelay = saving.future;
      await dragAndDrop(tester, 'Breakfast', -80);

      expectAbove(tester, 'Breakfast', 'Dinner');

      saving.complete();
      await tester.pumpAndSettle();

      expectAbove(tester, 'Breakfast', 'Dinner');
    });

    testOnChristmas('goes back when it was not saved', (tester) async {
      await openGroup(tester, threeDays());
      storage.isBroken = true;
      await dragAndDrop(tester, 'Breakfast', -80);

      expect(find.text('The new order wasn’t saved. Try again.'), findsOne);
      expectAbove(tester, 'Dinner', 'Breakfast');
    });

    testOnChristmas('never undoes an edit that is still being saved', (
      tester,
    ) async {
      final saving = Completer<void>();
      await openGroup(tester, threeDays());
      await tapOn(tester, expenseTile('Hotel'));
      await enter(tester, titleField(), 'Hostel');
      storage.saveDelay = saving.future;
      await tester.tap(find.text('Save'));
      await tester.pump();
      await dragAndDrop(tester, 'Breakfast', -80);
      saving.complete();
      await tester.pumpAndSettle();

      expect(savedOrder(), contains('Hostel'));
      expect(expenseTile('Hostel'), findsOne);
    });

    testOnChristmas('keeps two moves made in quick succession', (tester) async {
      final group = friends()
          .spend('Breakfast', 1000)
          .spend('Lunch', 1000)
          .spend('Dinner', 1000);
      final saving = Completer<void>();
      await openGroup(tester, group);
      storage.saveDelay = saving.future;
      await tabTo(tester, expenseTile('Dinner'));
      await pressWithAlt(tester, LogicalKeyboardKey.arrowDown);
      await pressWithAlt(tester, LogicalKeyboardKey.arrowDown);
      saving.complete();
      await tester.pumpAndSettle();

      expect(savedOrder(), ['Lunch', 'Breakfast', 'Dinner']);
      expectAbove(tester, 'Breakfast', 'Dinner');
    });

    testOnChristmas('keeps the list scrollable after a tiny drag', (
      tester,
    ) async {
      await openGroup(tester, longDay());
      final gesture = await tester.startGesture(
        tester.getCenter(handle('New 30')),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(0, 3));
      await gesture.up();
      await tester.pumpAndSettle();
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getCenter(find.byType(RecordsView)),
          scrollDelta: const Offset(0, 9000),
        ),
      );
      await tester.pumpAndSettle();

      expect(expenseTile('Old 1').hitTestable(), findsOne);
    });

    for (final (day, second) in [
      ('the same day', 'Snack'),
      ('another day', 'Hotel'),
    ]) {
      testOnChristmas('keeps a drop when an expense in $day is grabbed right '
          'after it', (tester) async {
        await openGroup(tester, threeDays().spend('Snack', 500));
        final gesture = await startDragging(tester, 'Breakfast');
        await dragBy(tester, gesture, -80);
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 50));
        final next = await startDragging(tester, second);
        await dragBy(tester, next, 80);
        await next.up();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(savedOrder(), [
          'Snack',
          'Breakfast',
          'Dinner',
          'Fuel',
          'Hotel',
          'Flight',
        ]);
      });
    }

    for (final size in [phone, wideWindow]) {
      testOnChristmas('is also the order for the Tab key, $size', (
        tester,
      ) async {
        await openGroup(tester, longDay(), size: size);
        await tabTo(tester, expenseTile('New 30'));
        await press(tester, LogicalKeyboardKey.tab);

        expect(hasFocus(tester, expenseTile('New 29')), isTrue);
      });

      testOnChristmas('does not trap the Tab key in a scrolled list, $size', (
        tester,
      ) async {
        await openGroup(tester, longDay(), size: size);
        await tabTo(tester, expenseTile('New 30'));
        for (var pages = 0; pages < 3; pages++) {
          await press(tester, LogicalKeyboardKey.pageDown);
        }
        await tabTo(tester, find.widgetWithText(FilledButton, 'Add expense'));
        await tabTo(tester, find.byType(BackButton));

        expect(hasFocus(tester, find.byType(BackButton)), isTrue);
      });
    }

    testOnChristmas('keeps a moved expense on the screen and selected', (
      tester,
    ) async {
      await openGroup(tester, longDay());
      await tabTo(tester, expenseTile('New 30'));
      for (var presses = 0; presses < 29; presses++) {
        await pressWithAlt(tester, LogicalKeyboardKey.arrowDown);
      }

      expect(savedOrder()[29], 'New 30');
      expect(expenseTile('New 30').hitTestable(), findsOne);

      await press(tester, LogicalKeyboardKey.space);

      expect(typed(tester, titleField()), 'New 30');
    });

    testOnChristmas('changes with the keyboard', (tester) async {
      await openGroup(tester, threeDays());
      await tabTo(tester, expenseTile('Dinner'));
      await press(tester, LogicalKeyboardKey.arrowDown);
      await pressWithAlt(tester, LogicalKeyboardKey.arrowUp);

      expect(savedOrder().take(3), ['Breakfast', 'Dinner', 'Fuel']);

      await pressWithAlt(tester, LogicalKeyboardKey.arrowUp);

      expect(savedOrder().take(3), ['Breakfast', 'Dinner', 'Fuel']);

      await pressWithAlt(tester, LogicalKeyboardKey.arrowDown);
      await pressWithAlt(tester, LogicalKeyboardKey.arrowDown);

      expect(savedOrder().take(3), ['Dinner', 'Breakfast', 'Fuel']);

      await press(tester, LogicalKeyboardKey.space);

      expect(typed(tester, titleField()), 'Breakfast');
    });

    testOnChristmas('changes with a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await openGroup(tester, threeDays());
      final breakfast = tester.getSemantics(expenseTile('Breakfast'));

      expect(
        breakfast,
        isSemantics(
          label: 'Breakfast\nYou paid\n\$10.00',
          isButton: true,
          hasTapAction: true,
          customActions: const [
            CustomSemanticsAction(label: 'Move to the start'),
            CustomSemanticsAction(label: 'Move up'),
          ],
        ),
      );

      tester.semantics.customAction(
        find.semantics.byLabel(RegExp('Breakfast')),
        const CustomSemanticsAction(label: 'Move up'),
      );
      await tester.pumpAndSettle();

      expect(savedOrder().take(2), ['Breakfast', 'Dinner']);

      semantics.dispose();
    });
  });
}
