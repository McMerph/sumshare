import 'package:flutter/rendering.dart';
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

const cannotBeRemoved =
    'This person has expenses or repayments, so they can’t be removed.';
const currencyLocked = 'Can’t be changed after the first expense or repayment.';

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

  testWidgets('a new row left empty is ignored', (tester) async {
    await openSettingsOf(tester, roadTrip());
    await tap(tester, 'Add participant');
    await tap(tester, 'Save');

    expect(savedNames(), ['Alex', 'Sam', 'Jo']);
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

    testWidgets('when "you" has no name', (tester) async {
      await openSettingsOf(tester, friends());
      await tap(tester, 'Add participant');
      await tapOn(tester, youButton(3));
      await tap(tester, 'Save');

      expect(
        find.descendant(of: nameField(3), matching: find.text('Add a name.')),
        findsOne,
      );
      expect(hasFocus(tester, nameField(3)), isTrue);
      expect(saved().youId, 1);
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

  testWidgets('someone in a record stays, and the reason is shown', (
    tester,
  ) async {
    await openSettingsOf(tester, roadTrip().addParticipant('Kim'));
    await tapOn(tester, find.byTooltip('Remove Jo'));

    expect(
      find.descendant(of: nameField(2), matching: find.text(cannotBeRemoved)),
      findsOne,
    );

    await tapOn(tester, find.byTooltip('Remove Kim'));

    expect(find.text(cannotBeRemoved), findsNothing);

    await tap(tester, 'Save');

    expect(savedNames(), ['Alex', 'Sam', 'Jo']);
  });

  testWidgets('reasons are shown in full with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await resize(tester, phone);
    await openSettingsOf(tester, roadTrip());
    await tapOn(tester, find.byTooltip('Remove Jo'));

    for (final reason in [cannotBeRemoved, currencyLocked]) {
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(reason), matching: find.byType(RichText)),
      );
      expect(text.didExceedMaxLines, isFalse, reason: reason);
    }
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

  group('the currency', () {
    testWidgets('can change while there are no records', (tester) async {
      await openSettingsOf(tester, friends());

      expect(find.text(currencyLocked), findsNothing);

      await tapOn(tester, currencyField());
      await tap(tester, 'Afghan Afghani');
      await tap(tester, 'Save');

      expect(find.text('Afghan Afghani'), findsOne);
      expect(saved().currency.code, 'AFN');
    });

    testWidgets('stays once there is a record, and the reason is shown', (
      tester,
    ) async {
      await openSettingsOf(tester, roadTrip());

      expect(find.text(currencyLocked), findsOne);

      await tapOn(tester, currencyField());

      expect(find.text('Used in your region'), findsNothing);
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
