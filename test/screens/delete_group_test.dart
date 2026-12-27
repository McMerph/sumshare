import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/domain/group_record.dart';

import 'expense_actions.dart';
import 'group_settings_actions.dart';
import 'memory_storage.dart';
import 'screen_actions.dart';

final christmas = CalendarDate(2026, 12, 25);

extension on Group {
  Group spend(String title) => this.addExpense(
    title: title,
    date: christmas,
    contributions: const [Contribution(payerId: 1, amount: 9000)],
    sharedByIds: {1, 2, 3},
  );

  Group repay() =>
      addRepayment(fromId: 2, toId: 1, amount: 1000, date: christmas);
}

void main() {
  late MemoryStorage storage;

  setUp(() => storage = MemoryStorage());

  Future<void> openSettingsOf(
    WidgetTester tester,
    Group group, {
    List<Group> others = const [],
  }) async {
    storage.groups = [group, ...others];
    await openAppWith(tester, storage);
    await tap(tester, group.name);
    await openGroupSettings(tester);
  }

  testWidgets('a deleted group is gone from the list, and the others stay', (
    tester,
  ) async {
    await openSettingsOf(
      tester,
      Group.create(id: 2, name: 'Flat'),
      others: [friends()],
    );
    await tap(tester, 'Delete group');

    expect(find.text('Delete “Flat”?'), findsOne);

    await tap(tester, 'Delete');

    expect(find.text('Group deleted'), findsOne);
    expect(find.text('Group settings'), findsNothing);
    expect(find.text('Flat'), findsNothing);
    expect(find.text('Road trip').hitTestable(), findsOne);
    expect(storage.groups.single.name, 'Road trip');
  });

  group('the confirmation', () {
    final groupByExplanation = {
      '2 expenses and 1 repayment will be deleted too. This can’t be undone.':
          friends().spend('Hotel').spend('Fuel').repay(),
      '1 expense and 2 repayments will be deleted too. This can’t be undone.':
          friends().spend('Hotel').repay().repay(),
      '1 expense will be deleted too. This can’t be undone.': friends().spend(
        'Hotel',
      ),
      '2 repayments will be deleted too. This can’t be undone.': friends()
          .repay()
          .repay(),
      'This can’t be undone.': friends(),
    };
    for (final MapEntry(key: explanation, value: group)
        in groupByExplanation.entries) {
      testWidgets('says “$explanation”', (tester) async {
        await openSettingsOf(tester, group);
        await tap(tester, 'Delete group');

        expect(find.text(explanation), findsOne);
      });
    }
  });

  testWidgets('deleting the last group shows the empty list', (tester) async {
    await openSettingsOf(tester, friends());
    await tap(tester, 'Delete group');
    await tap(tester, 'Delete');

    expect(find.textContaining('A group is people').hitTestable(), findsOne);
  });

  testWidgets('cancelling keeps the group and everything typed', (
    tester,
  ) async {
    await openSettingsOf(tester, friends().spend('Hotel'));
    await enter(tester, groupNameField(), 'Summer trip');
    await tap(tester, 'Delete group');

    expect(find.text('Delete “Road trip”?'), findsOne);

    await tap(tester, 'Cancel');

    expect(typed(tester, groupNameField()), 'Summer trip');
    expect(storage.groups.single.name, 'Road trip');
    expect(storage.groups.single.expenses.single.title, 'Hotel');
  });

  testWidgets('a group with unsaved changes can be deleted', (tester) async {
    await openSettingsOf(tester, friends());
    await enter(tester, groupNameField(), 'Summer trip');
    await tap(tester, 'Delete group');
    await tap(tester, 'Delete');

    expect(find.text('Discard your changes?'), findsNothing);
    expect(find.text('Group deleted'), findsOne);
    expect(storage.groups, isEmpty);
  });

  testWidgets('a failed deletion keeps the group and says so', (tester) async {
    await openSettingsOf(tester, friends());
    await tap(tester, 'Delete group');
    storage.isBroken = true;
    await tap(tester, 'Delete');

    expect(
      find.text('The group wasn’t deleted. Try again.').hitTestable(),
      findsOne,
    );
    expect(find.text('Group deleted'), findsNothing);

    storage.isBroken = false;
    await tap(tester, 'Delete group');
    await tap(tester, 'Delete');

    expect(storage.groups, isEmpty);
  });

  testWidgets('moving a record meanwhile never brings the group back', (
    tester,
  ) async {
    final deleting = Completer<void>();
    await resize(tester, wideWindow);
    await openSettingsOf(tester, friends().spend('Hotel').spend('Fuel'));
    await tap(tester, 'Delete group');
    storage.saveDelay = deleting.future;
    await tap(tester, 'Delete');
    await tester.timedDrag(
      find.descendant(
        of: recordTile('Hotel'),
        matching: find.byIcon(Icons.drag_indicator),
      ),
      const Offset(0, -80),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    deleting.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Group deleted'), findsOne);
    expect(storage.groups, isEmpty);
  });
}
