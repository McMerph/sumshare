import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/domain/group_record.dart';

import 'expense_actions.dart';
import 'memory_storage.dart';
import 'repayment_actions.dart';
import 'screen_actions.dart';

const alexId = 1, samId = 2, joId = 3;
final today = CalendarDate(2026, 12, 25);
final yesterday = CalendarDate(2026, 12, 24);

extension on Group {
  Group spend(
    String title,
    int amount, {
    required int payerId,
    Set<int> sharedByIds = const {alexId, samId, joId},
  }) => this.addExpense(
    title: title,
    date: today,
    contributions: [Contribution(payerId: payerId, amount: amount)],
    sharedByIds: sharedByIds,
  );

  Group repay(int fromId, int toId, int amount, {String note = ''}) =>
      addRepayment(
        fromId: fromId,
        toId: toId,
        amount: amount,
        date: today,
        note: note,
      );
}

Group roadTrip() => friends()
    .spend('Hotel', 9000, payerId: alexId)
    .spend('Fuel', 3000, payerId: samId);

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
    await tap(tester, group.name);
  }

  Repayment savedRepayment() => storage.groups.single.repayments.single;

  group('a suggested repayment', () {
    testOnChristmas('fills in the form, and saving it settles Jo', (
      tester,
    ) async {
      await openGroup(tester, roadTrip());

      expect(find.text('To settle up'), findsOne);
      expect(find.text(r'Sam pays you $10.00'), findsOne);

      await tapOn(tester, recordButtonFor(r'Jo pays you $40.00'));

      expect(find.text('New repayment'), findsOne);
      expectRepayment(tester: tester, from: 'Jo', to: 'You', amount: '40');

      await enter(tester, noteField(), 'Cash at the airport');
      await tap(tester, 'Save');

      expect(find.text('Repayment saved'), findsOne);
      expect(find.text('New repayment'), findsNothing);
      expectBalances({'You': r'+$10.00', 'Sam': r'−$10.00', 'Jo': r'$0.00'});
      expect(find.text(r'Jo pays you $40.00'), findsNothing);
      expect(
        find.descendant(
          of: recordTile('Jo repaid you'),
          matching: find.text('Cash at the airport'),
        ),
        findsOne,
      );
      expect(savedRepayment().date, today);
    });
  });

  group('a repayment that was not suggested', () {
    testOnChristmas('can be between any two people', (tester) async {
      await openGroup(tester, roadTrip());
      await tap(tester, 'Record repayment');

      expectRepayment(tester: tester, from: 'Jo', to: 'You', amount: '');

      await choose(tester, 'To', 'Sam');
      await choose(tester, 'From', 'You');
      await enter(tester, repaymentAmount(), '5');
      await tap(tester, 'Save');
      await tap(tester, r'Record $5.00');

      expect(
        (
          savedRepayment().fromId,
          savedRepayment().toId,
          savedRepayment().amount,
        ),
        (alexId, samId, 500),
      );
      expect(recordTile('You repaid Sam'), findsOne);
    });

    testOnChristmas('never offers the person chosen in the other field', (
      tester,
    ) async {
      await openGroup(tester, roadTrip());
      await tap(tester, 'Record repayment');
      await tapOn(tester, participantField('To'));

      expect(find.text('Sam').hitTestable(), findsOne);
      expect(find.text('Jo').hitTestable(), findsNothing);
    });

    testOnChristmas('can change its direction in a group of two', (
      tester,
    ) async {
      await openGroup(
        tester,
        Group.create(
          id: 1,
          name: 'Flat',
        ).addParticipant('Alex').addParticipant('Robin'),
      );
      await tap(tester, 'Record repayment');

      expectRepayment(tester: tester, from: 'Alex', to: 'Robin', amount: '');

      await tapOn(tester, find.byTooltip('Switch From and To'));

      expectRepayment(tester: tester, from: 'Robin', to: 'Alex', amount: '');
    });

    testOnChristmas('is not offered without two people', (tester) async {
      await openGroup(
        tester,
        Group.create(id: 1, name: 'Flat').addParticipant('Alex'),
      );

      expect(find.text('Record repayment'), findsNothing);
    });

    testOnChristmas('needs an amount', (tester) async {
      await openGroup(tester, roadTrip());
      await tap(tester, 'Record repayment');
      for (final (text, problem) in [
        ('', 'Enter the amount.'),
        ('0', 'Enter the amount.'),
        ('5 0', 'This amount can’t be read. Type it like this: 1,234.50'),
        (
          '1000000000000',
          r'The amount can’t be more than $999,999,999,999.99.',
        ),
      ]) {
        await enter(tester, repaymentAmount(), text);
        await tap(tester, 'Save');

        expect(find.text(problem), findsOne, reason: '"$text"');
      }
      expect(storage.groups.single.repayments, isEmpty);
    });

    testOnChristmas('can have another date', (tester) async {
      await openGroup(tester, roadTrip());
      await tapOn(tester, recordButtonFor(r'Jo pays you $40.00'));
      await tapOn(tester, find.widgetWithText(TextButton, 'Today'));
      await tap(tester, '24');
      await tap(tester, 'OK');
      await tap(tester, 'Save');

      expect(savedRepayment().date, yesterday);
      expectAbove(tester, 'Yesterday', 'Jo repaid you');
    });
  });

  testOnChristmas('suggestions start with whoever owes the most', (
    tester,
  ) async {
    const kimId = 4;
    await openGroup(
      tester,
      Group.create(id: 1, name: 'Road trip', currency: friends().currency)
          .addParticipant('Alex')
          .addParticipant('Sam')
          .addParticipant('Jo')
          .addParticipant('Kim')
          .spend('Taxi', 3500, payerId: alexId, sharedByIds: {joId})
          .spend('Coffee', 500, payerId: alexId, sharedByIds: {kimId})
          .spend('Lunch', 2000, payerId: samId, sharedByIds: {kimId}),
    );

    expectBalances({
      'Alex': r'+$40.00',
      'Sam': r'+$20.00',
      'Jo': r'−$35.00',
      'Kim': r'−$25.00',
    });
    expectAbove(tester, r'Jo pays Alex $35.00', r'Kim pays Sam $20.00');
    expectAbove(tester, r'Kim pays Sam $20.00', r'Kim pays Alex $5.00');
  });

  testOnChristmas('the Tab key reaches the suggestions in a big group', (
    tester,
  ) async {
    var group = roadTrip();
    for (var number = 1; number <= 40; number++) {
      group = group.addParticipant('Friend $number');
    }
    await openGroup(tester, group, size: phone);
    final firstSuggestion = find.widgetWithText(FilledButton, 'Record');
    for (var presses = 0; presses < 10; presses++) {
      if (firstSuggestion.evaluate().isNotEmpty &&
          hasFocus(tester, firstSuggestion.first)) {
        break;
      }
      await press(tester, LogicalKeyboardKey.tab);
    }

    expect(firstSuggestion.first.hitTestable(), findsOne);
    expect(hasFocus(tester, firstSuggestion.first), isTrue);
  });

  group('once everyone is settled', () {
    testOnChristmas('the balances say so', (tester) async {
      await openGroup(
        tester,
        roadTrip().repay(joId, alexId, 4000).repay(samId, alexId, 1000),
      );

      expect(find.text('You are settled up'), findsOne);
      expect(find.text('Nobody owes anything.'), findsOne);
      expect(find.text('To settle up'), findsNothing);
      expect(find.text('Record repayment'), findsOne);
    });

    testOnChristmas('the balances say so in a group of one', (tester) async {
      await openGroup(
        tester,
        Group.create(id: 1, name: 'Flat')
            .addParticipant('Alex')
            .spend('Rent', 9000, payerId: alexId, sharedByIds: {alexId}),
      );

      expect(find.text('Nobody owes anything.'), findsOne);
      expect(find.text('Record repayment'), findsNothing);
    });
  });

  testOnChristmas('a new group does not say that nobody owes anything', (
    tester,
  ) async {
    await openGroup(tester, friends());

    expect(find.text('Record repayment'), findsOne);
    expect(find.text('Nobody owes anything.'), findsNothing);
  });

  group('an overpayment', () {
    testOnChristmas('can be corrected or recorded after a warning', (
      tester,
    ) async {
      await openGroup(tester, roadTrip().repay(joId, alexId, 4000));
      await tapOn(tester, recordButtonFor(r'Sam pays you $10.00'));
      await enter(tester, repaymentAmount(), '25');
      await tap(tester, 'Save');

      expect(find.text(r'Sam owes only $10.00'), findsOne);
      expect(
        find.text(
          r'The other $15.00 is paid in advance. The group will owe it to Sam.',
        ),
        findsOne,
      );

      await tap(tester, 'Change amount');

      expect(hasFocus(tester, repaymentAmount()), isTrue);
      expect(typed(tester, repaymentAmount()), '25');
      expect(storage.groups.single.repayments, hasLength(1));

      await tap(tester, 'Save');
      await tap(tester, r'Record $25.00');

      expect(find.text(r'You pay Sam $15.00'), findsOne);
      expectBalances({'You': r'−$15.00', 'Sam': r'+$15.00', 'Jo': r'$0.00'});
    });

    testOnChristmas('does not count the old amount while editing', (
      tester,
    ) async {
      await openGroup(tester, roadTrip().repay(samId, alexId, 2500));
      await tapOn(tester, recordTile('Sam repaid you'));
      await enter(tester, repaymentAmount(), '10');
      await tap(tester, 'Save');

      expect(find.text('Repayment saved'), findsOne);
      expect(savedRepayment().amount, 1000);
    });

    for (final (from, to, title, explanation) in [
      (
        'You',
        'Sam',
        'You don’t owe anything',
        r'The whole $50.00 is paid in advance. The group will owe it to you.',
      ),
      (
        'Kim',
        'Sam',
        'Kim doesn’t owe anything',
        r'The whole $50.00 is paid in advance. The group will owe it to Kim.',
      ),
      (
        'Jo',
        'You',
        r'You are owed only $20.00',
        r'The other $30.00 is too much. You will owe it to the group.',
      ),
      (
        'Jo',
        'Sam',
        r'Sam is owed only $40.00',
        r'The other $10.00 is too much. Sam will owe it to the group.',
      ),
      (
        'Jo',
        'Kim',
        'Kim isn’t owed anything',
        r'The whole $50.00 is too much. Kim will owe it to the group.',
      ),
    ]) {
      testOnChristmas('of \$50 from $from to $to says "$title"', (
        tester,
      ) async {
        await openGroup(
          tester,
          friends()
              .addParticipant('Kim')
              .spend('Taxi', 2000, payerId: alexId, sharedByIds: {joId})
              .spend('Hotel', 4000, payerId: samId, sharedByIds: {joId}),
        );
        await tap(tester, 'Record repayment');
        if (to != 'Sam') await choose(tester, 'To', to);
        if (from != 'Jo') await choose(tester, 'From', from);
        await enter(tester, repaymentAmount(), '50');
        await tap(tester, 'Save');

        expect(find.text(title), findsOne);
        expect(find.text(explanation), findsOne);
      });
    }

    for (final (from, to, title, explanation) in [
      (
        'You',
        'Jo',
        r'You owe only $20.00',
        r'The other $30.00 is paid in advance. The group will owe it to you.',
      ),
      (
        'Sam',
        'You',
        'You aren’t owed anything',
        r'The whole $50.00 is too much. You will owe it to the group.',
      ),
    ]) {
      testOnChristmas('of \$50 from $from to $to says "$title"', (
        tester,
      ) async {
        await openGroup(
          tester,
          friends()
              .spend('Taxi', 2000, payerId: joId, sharedByIds: {alexId})
              .spend('Hotel', 6000, payerId: joId, sharedByIds: {samId}),
        );
        await tap(tester, 'Record repayment');
        if (from == 'You') {
          await choose(tester, 'From', 'You');
        } else {
          await choose(tester, 'To', 'You');
        }
        await enter(tester, repaymentAmount(), '50');
        await tap(tester, 'Save');

        expect(find.text(title), findsOne);
        expect(find.text(explanation), findsOne);
      });
    }
  });

  group('a recorded repayment', () {
    testOnChristmas('shows both names in full in a narrow window', (
      tester,
    ) async {
      await openGroup(
        tester,
        roadTrip().repay(samId, joId, 123450),
        size: const Size(600, 700),
      );

      final names = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('Sam repaid Jo'),
          matching: find.byType(RichText),
        ),
      );
      expect(names.didExceedMaxLines, isFalse);
    });

    testOnChristmas('opens with everything that was saved', (tester) async {
      await openGroup(
        tester,
        roadTrip().addRepayment(
          fromId: samId,
          toId: joId,
          amount: 1250,
          date: yesterday,
          note: 'By card',
        ),
      );
      await tapOn(tester, recordTile('Sam repaid Jo'));

      expect(find.text('Edit repayment'), findsOne);
      expectRepayment(tester: tester, from: 'Sam', to: 'Jo', amount: '12.50');
      expect(typed(tester, noteField()), 'By card');
      expect(find.widgetWithText(TextButton, 'Yesterday'), findsOne);
      expect(
        tester.widget<ListTile>(recordTile('Sam repaid Jo')).selected,
        isTrue,
      );

      await tapOn(tester, find.byType(CloseButton));

      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.text('Edit repayment'), findsNothing);
    });

    testOnChristmas(
      'can be deleted after a question, and the balances return',
      (tester) async {
        await openGroup(tester, roadTrip().repay(joId, alexId, 4000));
        await tapOn(tester, recordTile('Jo repaid you'));
        await tap(tester, 'Delete repayment');

        expect(find.text('Delete this repayment?'), findsOne);
        expect(
          find.text(
            r'$40.00 will no longer count in anyone’s balance. '
            'This can’t be undone.',
          ),
          findsOne,
        );

        await tap(tester, 'Delete');

        expect(find.text('Repayment deleted'), findsOne);
        expect(find.text(r'Jo pays you $40.00'), findsOne);
        expect(storage.groups.single.repayments, isEmpty);
      },
    );

    testOnChristmas('can be moved between expenses', (tester) async {
      await openGroup(tester, roadTrip().repay(joId, alexId, 4000));
      await tabTo(tester, recordTile('Jo repaid you'));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);

      expectAbove(tester, 'Fuel', 'Jo repaid you');
      expectAbove(tester, 'Jo repaid you', 'Hotel');
      expect(
        storage.groups.single.recordsNewestFirst.map((record) => record.id),
        [2, 3, 1],
      );
    });

    testOnChristmas('stays open with a message when storage fails', (
      tester,
    ) async {
      await openGroup(tester, roadTrip().repay(joId, alexId, 4000));
      await tapOn(tester, recordTile('Jo repaid you'));
      await enter(tester, repaymentAmount(), '30');
      storage.isBroken = true;
      await tap(tester, 'Save');

      expect(find.text('The repayment wasn’t saved. Try again.'), findsOne);
      expect(typed(tester, repaymentAmount()), '30');

      await tap(tester, 'Delete repayment');
      await tap(tester, 'Delete');

      expect(find.text('The repayment wasn’t deleted. Try again.'), findsOne);
      expect(savedRepayment().amount, 4000);
    });
  });

  testOnChristmas('closing a new repayment asks before losing a change', (
    tester,
  ) async {
    await openGroup(tester, roadTrip());
    await tapOn(tester, recordButtonFor(r'Jo pays you $40.00'));
    await tapOn(tester, find.byTooltip('Switch From and To'));
    await tapOn(tester, find.byType(CloseButton));

    expect(find.text('Discard this repayment?'), findsOne);

    await tap(tester, 'Discard');

    expect(find.text('New repayment'), findsNothing);
    expect(storage.groups.single.repayments, isEmpty);
  });

  testOnChristmas('turning the device keeps an open repayment', (tester) async {
    await openGroup(tester, roadTrip(), size: phone);
    await tapOn(tester, recordButtonFor(r'Jo pays you $40.00'));
    await choose(tester, 'To', 'Sam');
    await enter(tester, repaymentAmount(), '12');
    await resize(tester, wideWindow);

    expectRepayment(tester: tester, from: 'Jo', to: 'Sam', amount: '12');
  });

  testOnChristmas('the keyboard alone can record a repayment', (tester) async {
    await openGroup(tester, roadTrip());
    await tabTo(tester, find.widgetWithText(TextButton, 'Record repayment'));
    await press(tester, LogicalKeyboardKey.space);
    tester.testTextInput.enterText('10');
    await tester.pump();
    await tabTo(tester, participantField('From'));
    await press(tester, LogicalKeyboardKey.space);
    await press(tester, LogicalKeyboardKey.escape);

    expect(find.text('New repayment'), findsOne);
    expectRepayment(tester: tester, from: 'Jo', to: 'You', amount: '10');

    await press(tester, LogicalKeyboardKey.space);
    await press(tester, LogicalKeyboardKey.arrowUp);
    await press(tester, LogicalKeyboardKey.enter);

    expectRepayment(tester: tester, from: 'Sam', to: 'You', amount: '10');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expectBalances({'You': r'+$40.00', 'Sam': r'$0.00', 'Jo': r'−$40.00'});
  });

  testOnChristmas('the keyboard cannot open a list while saving', (
    tester,
  ) async {
    final saving = Completer<void>();
    await openGroup(tester, roadTrip());
    await tapOn(tester, recordButtonFor(r'Jo pays you $40.00'));
    await tabTo(tester, participantField('From'));
    storage.saveDelay = saving.future;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await press(tester, LogicalKeyboardKey.space);
    saving.complete();
    await tester.pumpAndSettle();

    expect(find.text('New repayment'), findsNothing);
    expect(savedRepayment().amount, 4000);
  });

  testOnChristmas('a suggestion can be saved right away with the keyboard', (
    tester,
  ) async {
    await openGroup(tester, roadTrip());
    await tapOn(tester, recordButtonFor(r'Jo pays you $40.00'));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(savedRepayment().amount, 4000);
  });

  testOnChristmas('a screen reader reads each suggestion and field together', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openGroup(tester, roadTrip());

    expect(
      tester.getSemantics(find.text(r'Jo pays you $40.00')),
      isSemantics(
        label: 'Jo pays you \$40.00\nRecord',
        isButton: true,
        hasTapAction: true,
      ),
    );

    await tapOn(tester, recordButtonFor(r'Jo pays you $40.00'));

    expect(
      tester.getSemantics(participantField('From')),
      isSemantics(label: 'From\nJo', isButton: true, hasTapAction: true),
    );

    semantics.dispose();
  });
}
