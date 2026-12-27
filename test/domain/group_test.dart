import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/conversion_rate.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/domain/group_currency.dart';
import 'package:sumshare/domain/group_record.dart';
import 'package:sumshare/domain/refusal.dart';

const alexId = 1, samId = 2, joId = 3, kimId = 4;
const everyoneIds = {alexId, samId, joId};
final friday = CalendarDate(2026, 12, 25);
final thursday = CalendarDate(2026, 12, 24);

const dollars = (code: 'USD', decimalPlaces: 2);
const euros = (code: 'EUR', decimalPlaces: 2);
const yen = (code: 'JPY', decimalPlaces: 0);
const dinars = (code: 'KWD', decimalPlaces: 3);

ConversionRate rateOf(int numerator, [int denominator = 1]) =>
    ConversionRate(BigInt.from(numerator), BigInt.from(denominator));

Group friends({GroupCurrency currency = noCurrency}) => Group.create(
  id: 1,
  name: 'Road trip',
  currency: currency,
).addParticipant('Alex').addParticipant('Sam').addParticipant('Jo');

Matcher isRefused(RefusalReason reason, {int? participantId}) => throwsA(
  isA<ChangeRefusedException>()
      .having((exception) => exception.reason, 'reason', reason)
      .having(
        (exception) => exception.participantId,
        'participantId',
        participantId,
      ),
);

extension on Group {
  Iterable<String> get namesInOrder =>
      participants.map((participant) => participant.name);

  Iterable<String> get labelsNewestFirst => recordsNewestFirst.map(
    (record) => switch (record) {
      Expense() => record.title,
      Repayment() => record.note,
    },
  );

  Group spend(
    String title,
    Map<int, int> paid, [
    Set<int> sharedByIds = everyoneIds,
  ]) => addExpense(
    title: title,
    date: friday,
    contributions: [
      for (final MapEntry(:key, :value) in paid.entries)
        Contribution(payerId: key, amount: value),
    ],
    sharedByIds: sharedByIds,
  );

  Group repay({
    required int fromId,
    required int toId,
    required int amount,
    CalendarDate? date,
    String note = '',
  }) => addRepayment(
    fromId: fromId,
    toId: toId,
    amount: amount,
    date: date ?? friday,
    note: note,
  );

  Group changeRepayment(
    int id, {
    required int fromId,
    required int toId,
    required int amount,
  }) => editRepayment(
    id,
    fromId: fromId,
    toId: toId,
    amount: amount,
    date: friday,
    note: '',
  );
}

Group roadTrip() =>
    friends().spend('Hotel', {alexId: 9000}).spend('Fuel', {samId: 3000});

Group fourMeals() => friends()
    .spend('Breakfast', {alexId: 1000})
    .spend('Lunch', {alexId: 1000})
    .spend('Coffee', {alexId: 501}, {alexId, samId})
    .spend('Dinner', {alexId: 1000});

Group fourFriends() => friends()
    .addParticipant('Kim')
    .spend('Taxi', {alexId: 3500}, {joId})
    .spend('Coffee', {alexId: 500}, {kimId})
    .spend('Lunch', {samId: 2000}, {kimId});

void main() {
  group('a new group', () {
    test('keeps its details and has nobody marked as "you"', () {
      final group = Group.create(
        id: 7,
        name: ' Road trip ',
        currency: (code: 'JPY', decimalPlaces: 0),
      );

      expect(group.id, 7);
      expect(group.name, 'Road trip');
      expect(group.currency, (code: 'JPY', decimalPlaces: 0));
      expect(group.youId, isNull);
    });

    test('can have no currency, which uses two decimal places', () {
      final group = Group.create(id: 1, name: 'Card game');

      expect(group.currency, (code: null, decimalPlaces: 2));
    });

    test('needs a name', () {
      expect(
        () => Group.create(id: 1, name: '  '),
        isRefused(RefusalReason.nameEmpty),
      );
    });

    test('keeps its details when something else changes', () {
      final group = Group.create(
        id: 7,
        name: 'Road trip',
        currency: (code: 'JPY', decimalPlaces: 0),
      ).addParticipant('Alex').chooseYou(alexId).addParticipant('Sam');

      expect(group.id, 7);
      expect(group.name, 'Road trip');
      expect(group.currency, (code: 'JPY', decimalPlaces: 0));
      expect(group.youId, alexId);
    });
  });

  test('"you" is someone in the group, and can be cleared', () {
    final samIsYou = friends().chooseYou(samId);

    expect(samIsYou.youId, samId);
    expect(samIsYou.chooseYou(null).youId, isNull);
    expect(
      () => friends().chooseYou(9),
      isRefused(RefusalReason.unknownParticipant),
    );
  });

  group('changing a group', () {
    test('gives it a new name, which it needs', () {
      expect(roadTrip().rename(' Summer trip ').name, 'Summer trip');
      expect(() => roadTrip().rename('  '), isRefused(RefusalReason.nameEmpty));
    });

    test('gives it another currency', () {
      expect(friends().hasRecords, isFalse);
      expect(friends().changeCurrency(yen).currency, yen);
    });
  });

  group('changing the currency of a group with records', () {
    test('converts and splits its expenses at the rate', () {
      final group = friends(currency: dollars)
          .spend('Taxi', {alexId: 1050})
          .changeCurrency(yen, rate: rateOf(150));

      expect(group.currency, yen);
      expect(group.expenses.single.total, 1575);
      expect(group.expenses.single.shareByParticipantId, {
        alexId: 525,
        samId: 525,
        joId: 525,
      });
    });

    test('at a rate of 1 follows the number of decimal places', () {
      final lunch = friends(currency: yen)
          .spend('Lunch', {alexId: 1000})
          .changeCurrency(dollars);
      final taxi = friends(currency: dollars)
          .spend('Taxi', {alexId: 1050})
          .changeCurrency(yen);

      expect(lunch.expenses.single.total, 100000);
      expect(lunch.expenses.single.shareByParticipantId, {
        alexId: 33334,
        samId: 33333,
        joId: 33333,
      });
      expect(taxi.expenses.single.total, 11);
      expect(taxi.expenses.single.shareByParticipantId, {
        alexId: 4,
        samId: 4,
        joId: 3,
      });
    });

    test('at a rate of 1 keeps every amount and saved share if the decimal '
        'places are the same', () {
      final withoutLunch = fourMeals().deleteExpense(2);

      for (final rate in [rateOf(1), rateOf(100, 100)]) {
        final group = withoutLunch.changeCurrency(euros, rate: rate);

        expect(group.currency, euros);
        expect(group.expenses.map((expense) => expense.shareByParticipantId), [
          {alexId: 334, samId: 333, joId: 333},
          {alexId: 251, samId: 250},
          {alexId: 333, samId: 334, joId: 333},
        ]);
      }
    });

    test('keeps every number and saved share if a cent becomes one unit', () {
      final before = fourMeals().deleteExpense(2);
      final unlisted = before.changeCurrency(
        unlistedCurrency('XYZ'),
        rate: rateOf(100),
      );
      final back = unlisted.changeCurrency(noCurrency, rate: rateOf(1, 100));

      for (final group in [unlisted, back]) {
        expect(group.expenses.map((expense) => expense.shareByParticipantId), [
          {alexId: 334, samId: 333, joId: 333},
          {alexId: 251, samId: 250},
          {alexId: 333, samId: 334, joId: 333},
        ]);
      }
      expect(unlisted.currency, (code: 'XYZ', decimalPlaces: 0));
      expect(back.currency, noCurrency);
    });

    test('is exact only if every amount and share keeps its value', () {
      final taxi = friends(currency: dollars).spend('Taxi', {alexId: 1050});
      final lunch = friends(currency: yen).spend('Lunch', {alexId: 1000});
      final twoPayers = friends(currency: dollars)
          .spend('Hotel', {alexId: 1050, samId: 1050});
      Group repaid(int amount) =>
          friends(currency: dollars)
              .repay(fromId: samId, toId: alexId, amount: amount);

      expect(taxi.convertsExactly(yen, rateOf(150)), isTrue);
      expect(taxi.convertsExactly(euros, rateOf(92, 100)), isTrue);
      expect(taxi.convertsExactly(unlistedCurrency('XYZ'), rateOf(3)), isFalse);
      expect(lunch.convertsExactly(unlistedCurrency('XYZ'), rateOf(1)), isTrue);
      expect(lunch.convertsExactly(dollars, rateOf(1)), isFalse);
      expect(twoPayers.convertsExactly(yen, rateOf(1)), isFalse);
      expect(repaid(200).convertsExactly(yen, rateOf(1)), isTrue);
      expect(repaid(250).convertsExactly(yen, rateOf(1)), isFalse);
      expect(repaid(1).convertsExactly(yen, rateOf(1)), isFalse);
    });

    test('keeps the numbers only at a rate of 1 and with the same decimal '
        'places', () {
      final group = friends(currency: dollars);

      expect(group.keepsNumbersIn(euros, rateOf(1)), isTrue);
      expect(group.keepsNumbersIn(euros, rateOf(100, 100)), isTrue);
      expect(group.keepsNumbersIn(euros, rateOf(92, 100)), isFalse);
      expect(group.keepsNumbersIn(yen, rateOf(1)), isFalse);
      expect(group.keepsNumbersIn(yen, rateOf(100)), isFalse);
    });

    test('converts at a rate that has no exact decimal', () {
      final group = friends()
          .spend('Hotel', {alexId: 9000})
          .repay(fromId: samId, toId: alexId, amount: 1000)
          .changeCurrency(dollars, rate: rateOf(1, 3));

      expect(group.expenses.single.total, 3000);
      expect(group.repayments.single.amount, 333);
    });

    test('works from and to no currency and an unlisted one', () {
      final group = friends(currency: yen)
          .spend('Hotel', {alexId: 9000})
          .changeCurrency(noCurrency, rate: rateOf(1, 100))
          .changeCurrency(unlistedCurrency('XYZ'), rate: rateOf(2));

      expect(group.currency, (code: 'XYZ', decimalPlaces: 0));
      expect(group.expenses.single.total, 180);
      expect(
        group.changeCurrency(yen, rate: rateOf(50)).expenses.single.total,
        9000,
      );
    });

    test('rounds each contribution and repayment once, and halves up', () {
      final group = friends(currency: dollars)
          .spend('Hotel', {alexId: 1050, samId: 1050, joId: 1049})
          .repay(fromId: joId, toId: samId, amount: 250)
          .repay(fromId: joId, toId: samId, amount: 249)
          .changeCurrency(yen);

      expect(
        group.expenses.single.contributions.map(
          (contribution) => contribution.amount,
        ),
        [11, 11, 10],
      );
      expect(group.repayments.map((repayment) => repayment.amount), [3, 2]);
    });

    test('never turns an amount into zero', () {
      final group = friends(currency: dollars)
          .spend('Gum', {alexId: 1, samId: 1})
          .repay(fromId: joId, toId: samId, amount: 1)
          .changeCurrency(yen, rate: rateOf(1, 1000));

      expect(group.expenses.single.total, 2);
      expect(group.repayments.single.amount, 1);
    });

    test('takes turns for leftovers again, in the order of adding', () {
      final group = friends(currency: dollars)
          .spend('Breakfast', {alexId: 999})
          .spend('Lunch', {alexId: 999})
          .spend('Dinner', {alexId: 999})
          .moveRecord(1, toIndex: 0)
          .changeCurrency(yen)
          .spend('Coffee', {alexId: 10});

      expect(group.expenses.map((expense) => expense.shareByParticipantId), [
        {alexId: 4, samId: 3, joId: 3},
        {alexId: 3, samId: 4, joId: 3},
        {alexId: 3, samId: 3, joId: 4},
        {alexId: 4, samId: 3, joId: 3},
      ]);
    });

    test('starts the turns with who was first for the oldest expense', () {
      final group = friends(currency: dollars)
          .spend('Breakfast', {alexId: 1000})
          .spend('Lunch', {alexId: 1000})
          .spend('Dinner', {alexId: 1000})
          .deleteExpense(1)
          .changeCurrency(yen);

      expect(group.expenses.map((expense) => expense.shareByParticipantId), [
        {alexId: 3, samId: 4, joId: 3},
        {alexId: 3, samId: 3, joId: 4},
      ]);
    });

    test('keeps everything else about the group and its records', () {
      final group = friends(currency: dollars)
          .chooseYou(samId)
          .addExpense(
            title: r'Taxi for $10',
            date: thursday,
            note: r'Sam paid $5 cash',
            contributions: const [Contribution(payerId: joId, amount: 1000)],
            sharedByIds: {alexId, joId},
          )
          .spend('Hotel', {alexId: 9000})
          .repay(
            fromId: samId,
            toId: alexId,
            amount: 1000,
            note: r'$10 at the airport',
          )
          .moveRecord(3, toIndex: 1)
          .changeCurrency(yen, rate: rateOf(150));
      final taxi = group.expenseWithId(1);
      final repayment = group.repaymentWithId(3);

      expect(group.name, 'Road trip');
      expect(group.youId, samId);
      expect(group.namesInOrder, ['Alex', 'Sam', 'Jo']);
      expect(group.labelsNewestFirst, [
        'Hotel',
        r'$10 at the airport',
        r'Taxi for $10',
      ]);
      expect(taxi.date, thursday);
      expect(taxi.note, r'Sam paid $5 cash');
      expect(taxi.contributions.single.payerId, joId);
      expect(taxi.shareByParticipantId, {alexId: 750, joId: 750});
      expect(repayment.date, friday);
      expect((repayment.fromId, repayment.toId), (samId, alexId));
      expect(repayment.amount, 1500);
    });

    test('always leaves balances that add up to zero', () {
      final messy = fourFriends()
          .spend('Gum', {alexId: 1, samId: 3}, {joId, kimId})
          .spend('Dinner', {samId: 3333, kimId: 6667}, {alexId, joId, kimId})
          .repay(fromId: joId, toId: alexId, amount: 1234)
          .repay(fromId: kimId, toId: samId, amount: 1);

      for (final currency in [yen, dollars, dinars]) {
        for (final rate in [
          rateOf(1),
          rateOf(15037, 100),
          rateOf(100, 15037),
          rateOf(92, 100),
          rateOf(1, 7),
          rateOf(1, 1000000),
          rateOf(25000),
        ]) {
          final group = messy.changeCurrency(currency, rate: rate);
          final reason = '$currency at ${rate.numerator}/${rate.denominator}';

          expect(group.balanceByParticipantId.values.sum, 0, reason: reason);
          for (final expense in group.expenses) {
            expect(
              expense.shareByParticipantId.values.sum,
              expense.total,
              reason: reason,
            );
            expect(
              expense.contributions.map((contribution) => contribution.amount),
              everyElement(isPositive),
              reason: reason,
            );
          }
          expect(
            group.repayments.map((repayment) => repayment.amount),
            everyElement(isPositive),
            reason: reason,
          );
        }
      }
    });

    test('needs a rate above zero', () {
      for (final rate in [rateOf(0), rateOf(-5), rateOf(1, 0)]) {
        expect(
          () => roadTrip().changeCurrency(yen, rate: rate),
          isRefused(RefusalReason.rateNotPositive),
        );
      }
    });

    test('is refused if an amount would get more than 12 whole digits', () {
      final withExpense = friends(currency: dollars)
          .spend('Island', {alexId: 99999999999999});
      final withRepayment = friends(currency: dollars)
          .repay(fromId: samId, toId: alexId, amount: 99999999999999);

      for (final group in [withExpense, withRepayment]) {
        expect(
          () => group.changeCurrency(yen),
          isRefused(RefusalReason.amountTooLarge),
        );
        expect(
          () => group.changeCurrency(dollars, rate: rateOf(1000000000000)),
          isRefused(RefusalReason.amountTooLarge),
        );
        expect(
          () =>
              group.changeCurrency(unlistedCurrency('XYZ'), rate: rateOf(100)),
          isRefused(RefusalReason.amountTooLarge),
        );
      }
      expect(
        withExpense
            .changeCurrency(dinars, rate: rateOf(1, 10))
            .expenses
            .single
            .total,
        99999999999999,
      );
    });

    test('keeps large amounts exact', () {
      final group = friends(currency: dollars)
          .spend('Island', {alexId: 99999999999999})
          .changeCurrency(
            dollars,
            rate: ConversionRate(
              BigInt.parse('99999999999999999999'),
              BigInt.parse('300000000000000000000'),
            ),
          );

      expect(group.expenses.single.total, 33333333333333);
    });
  });

  group('participants', () {
    test('need a unique name, ignoring case and surrounding spaces', () {
      expect(
        () => friends().addParticipant(' jo '),
        isRefused(RefusalReason.nameTaken),
      );
      expect(
        () => friends().addParticipant('  '),
        isRefused(RefusalReason.nameEmpty),
      );
      expect(
        friends()
            .addParticipant(' Jo B. ')
            .participants
            .map((participant) => participant.name),
        ['Alex', 'Sam', 'Jo', 'Jo B.'],
      );
    });

    test('can be renamed, including changing only the case', () {
      final group = friends().renameParticipants({joId: ' JO '});

      expect(group.namesInOrder, ['Alex', 'Sam', 'JO']);
    });

    test('can swap names', () {
      final group = friends().renameParticipants({
        alexId: 'Sam',
        samId: 'Alex',
      });

      expect(group.namesInOrder, ['Sam', 'Alex', 'Jo']);
    });

    test('keep their names if a new one is empty or taken', () {
      expect(
        () => friends().renameParticipants({alexId: 'Al', joId: ' sam'}),
        isRefused(RefusalReason.nameTaken, participantId: joId),
      );
      expect(
        () => friends().renameParticipants({samId: 'Al', joId: 'AL'}),
        isRefused(RefusalReason.nameTaken, participantId: joId),
      );
      expect(
        () => friends().renameParticipants({samId: '  '}),
        isRefused(RefusalReason.nameEmpty, participantId: samId),
      );
    });

    test('can only be renamed if they are in the group', () {
      expect(
        () => friends().renameParticipants({9: 'Kim'}),
        isRefused(RefusalReason.unknownParticipant),
      );
    });

    test('who are not kept leave, and their names can be used again', () {
      final group = friends().chooseYou(samId).keepParticipants({
        alexId: 'Alex',
        joId: 'Sam',
      });

      expect(group.namesInOrder, ['Alex', 'Sam']);
      expect(group.youId, isNull);
    });

    test('who are kept with a taken name are refused, not its owner', () {
      expect(
        () => friends().keepParticipants({
          alexId: 'Jo',
          samId: 'Sam',
          joId: 'Jo',
        }),
        isRefused(RefusalReason.nameTaken, participantId: alexId),
      );
    });

    test('can only be kept if they are in the group', () {
      expect(
        () => friends().keepParticipants({alexId: 'Alex', 9: 'Kim'}),
        isRefused(RefusalReason.unknownParticipant),
      );
    });

    test('who join do not take the leftover turn of someone not kept', () {
      const leeId = 4;
      final kimIsNext = friends()
          .addParticipant('Kim')
          .spend('Breakfast', {alexId: 1000})
          .spend('Lunch', {alexId: 1000})
          .spend('Coffee', {alexId: 1000});

      final group = kimIsNext
          .keepParticipants({alexId: 'Alex', samId: 'Sam', joId: 'Jo'})
          .addParticipant('Lee')
          .spend('Dinner', {alexId: 1001}, {alexId, samId, joId, leeId});

      expect(group.expenses.last.shareByParticipantId, {
        alexId: 251,
        samId: 250,
        joId: 250,
        leeId: 250,
      });
    });

    test('who join later start with a zero balance', () {
      expect(roadTrip().addParticipant('Kim').balanceByParticipantId, {
        alexId: 5000,
        samId: -1000,
        joId: -4000,
        kimId: 0,
      });
    });
  });

  group('expenses', () {
    test(r'Alex pays $90 and Sam $30, so Sam owes $10 and Jo owes $40', () {
      expect(roadTrip().balanceByParticipantId, {
        alexId: 5000,
        samId: -1000,
        joId: -4000,
      });
    });

    test(r'Jo still owes $10 after paying $60 for dinner with Alex', () {
      final group = roadTrip().spend('Dinner', {joId: 6000}, {alexId, joId});

      expect(group.balanceByParticipantId, {
        alexId: 2000,
        samId: -1000,
        joId: -1000,
      });
    });

    test(r'a summary shows that Jo paid $60 and has $70 in shares', () {
      final group = roadTrip().spend('Dinner', {joId: 6000}, {alexId, joId});

      final summary = group.summaryOf(joId);

      expect(summary.paid, 6000);
      expect(summary.share, 7000);
      expect(summary.balance, -1000);
    });

    test(r'Alex pays $60 and Sam $30 of one bill, so Jo owes $30', () {
      final group = friends().addExpense(
        title: 'Hotel',
        date: friday,
        contributions: const [
          Contribution(payerId: alexId, amount: 6000),
          Contribution(payerId: samId, amount: 3000),
        ],
        sharedByIds: everyoneIds,
      );

      expect(group.expenses.single.total, 9000);
      expect(group.balanceByParticipantId, {
        alexId: 3000,
        samId: 0,
        joId: -3000,
      });
    });

    test(r'Alex pays $20 for Sam only, so Sam owes $20', () {
      final group = friends().spend('Lunch', {alexId: 2000}, {samId});

      expect(group.balanceByParticipantId, {
        alexId: 2000,
        samId: -2000,
        joId: 0,
      });
    });

    test(
      'people take turns paying a leftover, skipping anyone not sharing',
      () {
        expect(
          fourMeals().expenses.map((expense) => expense.shareByParticipantId),
          [
            {alexId: 334, samId: 333, joId: 333},
            {alexId: 333, samId: 334, joId: 333},
            {alexId: 251, samId: 250},
            {alexId: 333, samId: 334, joId: 333},
          ],
        );
      },
    );

    test('an exact split does not change who is next for a leftover', () {
      final group = friends().spend('Hotel', {alexId: 9000}).spend(
        'Breakfast',
        {alexId: 1000},
      );

      expect(group.expenses.last.shareByParticipantId, {
        alexId: 334,
        samId: 333,
        joId: 333,
      });
    });

    test('someone who joins later waits their turn for a leftover', () {
      final group = friends()
          .spend('Lunch', {alexId: 1000})
          .spend('Lunch', {alexId: 1000})
          .spend('Lunch', {alexId: 1000})
          .addParticipant('Kim')
          .spend('Dinner', {alexId: 1001}, {alexId, samId, joId, kimId});

      expect(group.expenses.last.shareByParticipantId, {
        alexId: 251,
        samId: 250,
        joId: 250,
        kimId: 250,
      });
    });

    test('keep their date and note', () {
      final group = friends().addExpense(
        title: 'Dinner',
        date: thursday,
        note: ' Pizza by the harbour ',
        contributions: const [Contribution(payerId: alexId, amount: 3000)],
        sharedByIds: everyoneIds,
      );

      expect(group.expenses.single.date, thursday);
      expect(group.expenses.single.note, 'Pizza by the harbour');
    });

    test('are listed by date, and the one added last comes first in a day', () {
      Group spendOn(Group group, CalendarDate date, String title) =>
          group.addExpense(
            title: title,
            date: date,
            contributions: const [Contribution(payerId: alexId, amount: 900)],
            sharedByIds: everyoneIds,
          );
      var group = spendOn(friends(), friday, 'Breakfast');
      group = spendOn(group, thursday, 'Hotel');
      group = spendOn(group, friday, 'Lunch');
      group = spendOn(group, CalendarDate(2027, 1, 2), 'Flight');
      group = spendOn(group, thursday, 'Fuel');

      expect(group.labelsNewestFirst, [
        'Flight',
        'Lunch',
        'Breakfast',
        'Fuel',
        'Hotel',
      ]);
    });

    test('show how a new one would be split before it is added', () {
      final group = friends().spend('Breakfast', {alexId: 1000});

      final uneven = group.splitOfExpense(
        total: 1001,
        sharedByIds: {samId, joId},
      );
      final even = group.splitOfExpense(
        total: 1000,
        sharedByIds: {samId, joId},
      );

      expect(uneven.shareByParticipantId, {samId: 501, joId: 500});
      expect(uneven.takesLeftoverIds, {samId});
      expect(even.shareByParticipantId, {samId: 500, joId: 500});
      expect(even.takesLeftoverIds, isEmpty);
    });

    test('need a title', () {
      expect(
        () => friends().spend('  ', {alexId: 1000}),
        isRefused(RefusalReason.titleEmpty),
      );
    });

    test('need someone to share, someone to pay, and a positive amount', () {
      expect(
        () => friends().spend('Lunch', {alexId: 1000}, {}),
        isRefused(RefusalReason.nobodyShares),
      );
      expect(
        () => friends().spend('Lunch', {}),
        isRefused(RefusalReason.nobodyPaid),
      );
      expect(
        () => friends().spend('Lunch', {alexId: 0}),
        isRefused(RefusalReason.amountNotPositive),
      );
      expect(
        () => friends().spend('Lunch', {alexId: -1}),
        isRefused(RefusalReason.amountNotPositive),
      );
    });

    test('list each payer once', () {
      expect(
        () => friends().addExpense(
          title: 'Hotel',
          date: friday,
          contributions: const [
            Contribution(payerId: alexId, amount: 2000),
            Contribution(payerId: alexId, amount: 1000),
          ],
          sharedByIds: everyoneIds,
        ),
        isRefused(RefusalReason.payerRepeated),
      );
    });

    test('only involve people in the group', () {
      expect(
        () => friends().spend('Lunch', {9: 1000}),
        isRefused(RefusalReason.unknownParticipant),
      );
      expect(
        () => friends().spend('Lunch', {alexId: 1000}, {alexId, 9}),
        isRefused(RefusalReason.unknownParticipant),
      );
    });
  });

  group('changing an expense', () {
    Group threeMeals() => friends()
        .spend('Breakfast', {alexId: 1000})
        .spend('Lunch', {alexId: 1000})
        .spend('Dinner', {alexId: 1000});

    test('deleting one leaves the other splits unchanged', () {
      final group = fourMeals().deleteExpense(1);

      expect(group.expenses.map((expense) => expense.shareByParticipantId), [
        {alexId: 333, samId: 334, joId: 333},
        {alexId: 251, samId: 250},
        {alexId: 333, samId: 334, joId: 333},
      ]);
      expect(group.balanceByParticipantId, {
        alexId: 1584,
        samId: -918,
        joId: -666,
      });
    });

    test('deleting the latest one gives the leftover turn back', () {
      final group = friends()
          .spend('Breakfast', {alexId: 1000})
          .deleteExpense(1)
          .spend('Breakfast', {alexId: 1000});

      expect(group.expenses.single.shareByParticipantId, {
        alexId: 334,
        samId: 333,
        joId: 333,
      });
    });

    test('deleting the latest two in any order gives both turns back', () {
      final lunchFirst = threeMeals().deleteExpense(2).deleteExpense(3);
      final dinnerFirst = threeMeals().deleteExpense(3).deleteExpense(2);

      for (final group in [lunchFirst, dinnerFirst]) {
        expect(
          group
              .spend('Snack', {alexId: 1000})
              .expenses
              .last
              .shareByParticipantId,
          {alexId: 333, samId: 334, joId: 333},
        );
      }
    });

    test('deleting an older one does not change who is next', () {
      final group = friends()
          .spend('Breakfast', {alexId: 1000})
          .spend('Lunch', {alexId: 1000})
          .deleteExpense(1)
          .spend('Dinner', {alexId: 1000});

      expect(group.expenses.last.shareByParticipantId, {
        alexId: 333,
        samId: 333,
        joId: 334,
      });
    });

    test('a new payer, title, date, or note keeps the saved shares', () {
      final group = threeMeals().editExpense(
        2,
        title: 'Late lunch',
        date: thursday,
        note: 'cash',
        contributions: const [Contribution(payerId: joId, amount: 1000)],
        sharedByIds: everyoneIds,
      );
      final lunch = group.expenses[1];

      expect(lunch.title, 'Late lunch');
      expect(lunch.date, thursday);
      expect(lunch.note, 'cash');
      expect(lunch.shareByParticipantId, {alexId: 333, samId: 334, joId: 333});
      expect(group.balanceByParticipantId, {
        alexId: 1000,
        samId: -1000,
        joId: 0,
      });
    });

    test('a new date puts it at the top of that day', () {
      Group withBreakfastOn(CalendarDate date) => threeMeals().editExpense(
        1,
        title: 'Breakfast',
        date: date,
        note: '',
        contributions: const [Contribution(payerId: alexId, amount: 1000)],
        sharedByIds: everyoneIds,
      );
      final movedAwayAndBack = withBreakfastOn(thursday).editExpense(
        1,
        title: 'Breakfast',
        date: friday,
        note: '',
        contributions: const [Contribution(payerId: alexId, amount: 1000)],
        sharedByIds: everyoneIds,
      );

      expect(withBreakfastOn(friday).labelsNewestFirst, [
        'Dinner',
        'Lunch',
        'Breakfast',
      ]);
      expect(movedAwayAndBack.labelsNewestFirst, [
        'Breakfast',
        'Dinner',
        'Lunch',
      ]);
    });

    test('moving one within its day changes only the order in the list', () {
      final group = fourMeals();
      final lunchOnTop = group.moveRecord(2, toIndex: 0);
      final dinnerLast = group.moveRecord(4, toIndex: 3);

      expect(group.labelsNewestFirst, [
        'Dinner',
        'Coffee',
        'Lunch',
        'Breakfast',
      ]);
      expect(lunchOnTop.labelsNewestFirst, [
        'Lunch',
        'Dinner',
        'Coffee',
        'Breakfast',
      ]);
      expect(dinnerLast.labelsNewestFirst, [
        'Coffee',
        'Lunch',
        'Breakfast',
        'Dinner',
      ]);
      expect(lunchOnTop.balanceByParticipantId, group.balanceByParticipantId);
    });

    test('moving one leaves the other days as they were', () {
      final group = threeMeals()
          .addExpense(
            title: 'Fuel',
            date: thursday,
            contributions: const [Contribution(payerId: alexId, amount: 900)],
            sharedByIds: everyoneIds,
          )
          .addExpense(
            title: 'Hotel',
            date: thursday,
            contributions: const [Contribution(payerId: alexId, amount: 900)],
            sharedByIds: everyoneIds,
          )
          .moveRecord(4, toIndex: 0);

      expect(group.labelsNewestFirst, [
        'Dinner',
        'Lunch',
        'Breakfast',
        'Fuel',
        'Hotel',
      ]);
    });

    test('moving one does not change who is next for a leftover', () {
      final group = friends()
          .spend('Breakfast', {alexId: 1000})
          .spend('Lunch', {alexId: 1000})
          .moveRecord(1, toIndex: 0)
          .spend('Dinner', {alexId: 1000});

      expect(group.expenses.last.shareByParticipantId, {
        alexId: 333,
        samId: 333,
        joId: 334,
      });
    });

    test('a new total splits only that expense again', () {
      Group withLunchAt(Group group, int amount) => group.editExpense(
        2,
        title: 'Lunch',
        date: friday,
        note: '',
        contributions: [Contribution(payerId: alexId, amount: amount)],
        sharedByIds: everyoneIds,
      );
      final edited = withLunchAt(threeMeals(), 1100);

      expect(edited.expenses.map((expense) => expense.shareByParticipantId), [
        {alexId: 334, samId: 333, joId: 333},
        {alexId: 366, samId: 367, joId: 367},
        {alexId: 333, samId: 333, joId: 334},
      ]);
      expect(withLunchAt(edited, 1000).expenses[1].shareByParticipantId, {
        alexId: 333,
        samId: 334,
        joId: 333,
      });
    });

    test('editing the latest one updates who is next for a leftover', () {
      final group = friends()
          .spend('Breakfast', {alexId: 900})
          .editExpense(
            1,
            title: 'Breakfast',
            date: friday,
            note: '',
            contributions: const [Contribution(payerId: alexId, amount: 1000)],
            sharedByIds: everyoneIds,
          )
          .spend('Lunch', {alexId: 1000});

      expect(group.expenses.map((expense) => expense.shareByParticipantId), [
        {alexId: 334, samId: 333, joId: 333},
        {alexId: 333, samId: 334, joId: 333},
      ]);
    });

    test('editing an older one does not change who is next', () {
      final group = friends()
          .spend('Breakfast', {alexId: 1000})
          .spend('Lunch', {alexId: 1000})
          .editExpense(
            1,
            title: 'Breakfast',
            date: friday,
            note: '',
            contributions: const [Contribution(payerId: alexId, amount: 900)],
            sharedByIds: everyoneIds,
          )
          .spend('Dinner', {alexId: 1000});

      expect(group.expenses.last.shareByParticipantId, {
        alexId: 333,
        samId: 333,
        joId: 334,
      });
    });

    test('a new title for the latest one does not change who is next', () {
      final group = friends()
          .spend('Breakfast', {alexId: 1000})
          .editExpense(
            1,
            title: 'Brunch',
            date: friday,
            note: '',
            contributions: const [Contribution(payerId: alexId, amount: 1000)],
            sharedByIds: everyoneIds,
          )
          .spend('Lunch', {alexId: 1000});

      expect(group.expenses.last.shareByParticipantId, {
        alexId: 333,
        samId: 334,
        joId: 333,
      });
    });

    test('shows how it would be split before it is saved', () {
      final group = threeMeals();

      final lunchForTwo = group.splitOfExpense(
        editedExpenseId: 2,
        total: 1001,
        sharedByIds: {alexId, joId},
      );
      final unchangedDinner = group.splitOfExpense(
        editedExpenseId: 3,
        total: 1000,
        sharedByIds: everyoneIds,
      );

      expect(lunchForTwo.shareByParticipantId, {alexId: 500, joId: 501});
      expect(lunchForTwo.takesLeftoverIds, {joId});
      expect(unchangedDinner.shareByParticipantId, {
        alexId: 333,
        samId: 333,
        joId: 334,
      });
      expect(unchangedDinner.takesLeftoverIds, {joId});
    });

    test('shows who is really next, also when an older one is edited', () {
      int nextAfterEditing(Group group, int expenseId, int total) => group
          .splitOfExpense(
            editedExpenseId: expenseId,
            total: total,
            sharedByIds: everyoneIds,
          )
          .nextForLeftoverId;
      final twoMeals = friends().spend('Breakfast', {alexId: 1000}).spend(
        'Lunch',
        {alexId: 1000},
      );
      final kimJoinedLater = threeMeals().addParticipant('Kim');

      expect(nextAfterEditing(twoMeals, 1, 1000), joId);
      expect(nextAfterEditing(twoMeals, 1, 1100), joId);
      expect(nextAfterEditing(twoMeals, 2, 1000), joId);
      expect(nextAfterEditing(twoMeals, 2, 1100), alexId);
      expect(nextAfterEditing(kimJoinedLater, 3, 1000), alexId);
    });

    test('changing who shares it splits only that expense again', () {
      Group withLunchFor(Set<int> sharedByIds) => threeMeals().editExpense(
        2,
        title: 'Lunch',
        date: friday,
        note: '',
        contributions: const [Contribution(payerId: alexId, amount: 1000)],
        sharedByIds: sharedByIds,
      );

      expect(
        withLunchFor({samId, joId}).expenses
            .map((expense) => expense.shareByParticipantId),
        [
          {alexId: 334, samId: 333, joId: 333},
          {samId: 500, joId: 500},
          {alexId: 333, samId: 333, joId: 334},
        ],
      );
    });

    test(r'moving a $20 taxi from Sam to Jo makes Jo owe the $20', () {
      final group = friends()
          .spend('Taxi', {alexId: 2000}, {samId})
          .editExpense(
            1,
            title: 'Taxi',
            date: friday,
            note: '',
            contributions: const [Contribution(payerId: alexId, amount: 2000)],
            sharedByIds: {joId},
          );

      expect(group.balanceByParticipantId, {
        alexId: 2000,
        samId: 0,
        joId: -2000,
      });
    });

    test('follows the same rules as adding one', () {
      expect(
        () => threeMeals().editExpense(
          1,
          title: 'Breakfast',
          date: friday,
          note: '',
          contributions: const [Contribution(payerId: alexId, amount: 1000)],
          sharedByIds: {},
        ),
        isRefused(RefusalReason.nobodyShares),
      );
      expect(
        () => threeMeals().editExpense(
          1,
          title: '  ',
          date: friday,
          note: '',
          contributions: const [Contribution(payerId: alexId, amount: 1000)],
          sharedByIds: everyoneIds,
        ),
        isRefused(RefusalReason.titleEmpty),
      );
    });
  });

  group('repayments', () {
    test(r'of $10 from Sam and $40 from Jo settle the road trip', () {
      final group = roadTrip()
          .repay(fromId: samId, toId: alexId, amount: 1000)
          .repay(fromId: joId, toId: alexId, amount: 4000);

      expect(group.balanceByParticipantId, {alexId: 0, samId: 0, joId: 0});
      expect(group.suggestedRepayments, isEmpty);
    });

    test('keep their date and note, which can be edited', () {
      final group = roadTrip().addRepayment(
        fromId: joId,
        toId: alexId,
        amount: 4000,
        date: thursday,
        note: ' Cash at the airport ',
      );
      final edited = group.editRepayment(
        group.repayments.single.id,
        fromId: joId,
        toId: alexId,
        amount: 4000,
        date: friday,
        note: ' By card ',
      );

      expect(group.repayments.single.date, thursday);
      expect(group.repayments.single.note, 'Cash at the airport');
      expect(edited.repayments.single.date, friday);
      expect(edited.repayments.single.note, 'By card');
    });

    test('are listed with expenses, and the one added last comes first', () {
      final group = friends()
          .spend('Hotel', {alexId: 9000})
          .repay(fromId: joId, toId: alexId, amount: 1000, note: 'Cash')
          .spend('Fuel', {samId: 3000})
          .repay(
            fromId: joId,
            toId: alexId,
            amount: 500,
            date: thursday,
            note: 'Card',
          );

      expect(group.labelsNewestFirst, ['Fuel', 'Cash', 'Hotel', 'Card']);
    });

    test('can be moved above an expense of the same day, and back', () {
      final group = friends()
          .spend('Hotel', {alexId: 9000})
          .repay(fromId: joId, toId: alexId, amount: 1000, note: 'Cash')
          .spend('Fuel', {samId: 3000});
      final cashOnTop = group.moveRecord(2, toIndex: 0);
      final hotelOnTop = cashOnTop.moveRecord(1, toIndex: 0);

      expect(cashOnTop.labelsNewestFirst, ['Cash', 'Fuel', 'Hotel']);
      expect(hotelOnTop.labelsNewestFirst, ['Hotel', 'Cash', 'Fuel']);
      expect(cashOnTop.balanceByParticipantId, group.balanceByParticipantId);
    });

    test('go to the top of a new day, and otherwise keep their place', () {
      final group = friends()
          .repay(fromId: joId, toId: alexId, amount: 1000, note: 'Cash')
          .spend('Fuel', {samId: 3000})
          .addExpense(
            title: 'Hotel',
            date: thursday,
            contributions: const [Contribution(payerId: alexId, amount: 9000)],
            sharedByIds: everyoneIds,
          );
      Group withCashOn(CalendarDate date) => group.editRepayment(
        1,
        fromId: joId,
        toId: alexId,
        amount: 2000,
        date: date,
        note: 'Cash',
      );

      expect(withCashOn(friday).labelsNewestFirst, ['Fuel', 'Cash', 'Hotel']);
      expect(withCashOn(thursday).labelsNewestFirst, ['Fuel', 'Cash', 'Hotel']);
      expect(
        withCashOn(thursday).recordsNewestFirst.map((record) => record.date),
        [friday, thursday, thursday],
      );
    });

    test('stand on their own when an expense is deleted', () {
      final group = friends()
          .spend('Lunch', {alexId: 2000}, {samId})
          .repay(fromId: samId, toId: alexId, amount: 2000)
          .deleteExpense(1);

      expect(group.balanceByParticipantId, {
        alexId: -2000,
        samId: 2000,
        joId: 0,
      });
    });

    test('can be edited and deleted', () {
      final group = roadTrip().repay(fromId: samId, toId: alexId, amount: 100);

      expect(
        group
            .changeRepayment(3, fromId: joId, toId: alexId, amount: 4000)
            .balanceByParticipantId,
        {alexId: 1000, samId: -1000, joId: 0},
      );
      expect(group.deleteRepayment(3).balanceByParticipantId, {
        alexId: 5000,
        samId: -1000,
        joId: -4000,
      });
    });

    test('follow the same rules when edited', () {
      final group = roadTrip().repay(fromId: samId, toId: alexId, amount: 1000);

      expect(
        () =>
            group.changeRepayment(3, fromId: samId, toId: samId, amount: 1000),
        isRefused(RefusalReason.repaidThemselves),
      );
      expect(
        () => group.changeRepayment(3, fromId: samId, toId: alexId, amount: 0),
        isRefused(RefusalReason.amountNotPositive),
      );
      expect(
        () => group.changeRepayment(3, fromId: 9, toId: alexId, amount: 1000),
        isRefused(RefusalReason.unknownParticipant),
      );
    });

    test('need two different people and a positive amount', () {
      expect(
        () => roadTrip().repay(fromId: samId, toId: samId, amount: 100),
        isRefused(RefusalReason.repaidThemselves),
      );
      expect(
        () => roadTrip().repay(fromId: samId, toId: alexId, amount: 0),
        isRefused(RefusalReason.amountNotPositive),
      );
      expect(
        () => roadTrip().repay(fromId: samId, toId: alexId, amount: -1),
        isRefused(RefusalReason.amountNotPositive),
      );
      expect(
        () => roadTrip().repay(fromId: 9, toId: alexId, amount: 100),
        isRefused(RefusalReason.unknownParticipant),
      );
    });
  });

  test('changing a record that does not exist is refused', () {
    final group = roadTrip().repay(fromId: samId, toId: alexId, amount: 1000);
    final unknown = isRefused(RefusalReason.unknownRecord);

    expect(
      () => group.editExpense(
        9,
        title: 'Hotel',
        date: friday,
        note: '',
        contributions: const [Contribution(payerId: alexId, amount: 1000)],
        sharedByIds: everyoneIds,
      ),
      unknown,
    );
    expect(() => group.moveRecord(9, toIndex: 0), unknown);
    expect(() => group.deleteExpense(9), unknown);
    expect(
      () => group.changeRepayment(9, fromId: samId, toId: alexId, amount: 1000),
      unknown,
    );
    expect(() => group.deleteRepayment(9), unknown);
  });

  group('suggested repayments', () {
    test('match the largest balances first', () {
      expect(fourFriends().balanceByParticipantId, {
        alexId: 4000,
        samId: 2000,
        joId: -3500,
        kimId: -2500,
      });
      expect(fourFriends().suggestedRepayments, [
        (fromId: joId, toId: alexId, amount: 3500),
        (fromId: kimId, toId: samId, amount: 2000),
        (fromId: kimId, toId: alexId, amount: 500),
      ]);
    });

    Group chainOfDebts() => friends()
        .spend('Taxi', {alexId: 3000}, {samId})
        .spend('Tickets', {samId: 5000}, {joId});

    test('simplify debts that pass through someone else', () {
      final group = chainOfDebts();

      expect(group.balanceByParticipantId, {
        alexId: 3000,
        samId: 2000,
        joId: -5000,
      });
      expect(group.suggestedRepayments, [
        (fromId: joId, toId: alexId, amount: 3000),
        (fromId: joId, toId: samId, amount: 2000),
      ]);
    });

    test('can be ignored by repaying a different amount', () {
      Group joSendsAlex(int amount) =>
          chainOfDebts().repay(fromId: joId, toId: alexId, amount: amount);

      expect(joSendsAlex(1000).balanceByParticipantId, {
        alexId: 2000,
        samId: 2000,
        joId: -4000,
      });
      expect(joSendsAlex(3500).balanceByParticipantId, {
        alexId: -500,
        samId: 2000,
        joId: -1500,
      });
    });

    test('disappear once people have repaid everything in their own way', () {
      final first = fourFriends().repay(
        fromId: joId,
        toId: samId,
        amount: 1000,
      );
      final second = first.repay(fromId: joId, toId: alexId, amount: 2500);
      final third = second.repay(fromId: kimId, toId: alexId, amount: 1500);
      final last = third.repay(fromId: kimId, toId: samId, amount: 1000);

      expect(
        [
          first,
          second,
          third,
          last,
        ].map((group) => group.balanceByParticipantId),
        [
          {alexId: 4000, samId: 1000, joId: -2500, kimId: -2500},
          {alexId: 1500, samId: 1000, joId: 0, kimId: -2500},
          {alexId: 0, samId: 1000, joId: 0, kimId: -1000},
          {alexId: 0, samId: 0, joId: 0, kimId: 0},
        ],
      );
      expect(last.suggestedRepayments, isEmpty);
    });

    test('break ties between people who are owed by who joined first', () {
      final group = friends()
          .spend('Taxi', {samId: 2000}, {joId})
          .spend('Lunch', {alexId: 2000}, {joId});

      expect(group.suggestedRepayments, [
        (fromId: joId, toId: alexId, amount: 2000),
        (fromId: joId, toId: samId, amount: 2000),
      ]);
    });

    test('break ties between people who owe by who joined first', () {
      final group = fourFriends().repay(
        fromId: joId,
        toId: samId,
        amount: 1000,
      );

      expect(group.suggestedRepayments, [
        (fromId: joId, toId: alexId, amount: 2500),
        (fromId: kimId, toId: alexId, amount: 1500),
        (fromId: kimId, toId: samId, amount: 1000),
      ]);
    });
  });

  group('an overpayment', () {
    Overpayment? overpayment(int fromId, int toId, int amount) =>
        fourFriends().overpaymentOf(fromId: fromId, toId: toId, amount: amount);

    test('is more than the sender owes', () {
      expect(overpayment(kimId, alexId, 2500), isNull);
      expect(overpayment(kimId, alexId, 3000), (
        reason: OverpaymentReason.senderOwesLess,
        limit: 2500,
        extra: 500,
      ));
    });

    test('is more than the recipient is owed', () {
      expect(overpayment(joId, samId, 2000), isNull);
      expect(overpayment(joId, samId, 2500), (
        reason: OverpaymentReason.recipientIsOwedLess,
        limit: 2000,
        extra: 500,
      ));
    });

    test(
      'is any amount if the sender owes or the recipient is owed nothing',
      () {
        expect(overpayment(alexId, samId, 100), (
          reason: OverpaymentReason.senderOwesLess,
          limit: 0,
          extra: 100,
        ));
        expect(overpayment(joId, kimId, 100), (
          reason: OverpaymentReason.recipientIsOwedLess,
          limit: 0,
          extra: 100,
        ));
      },
    );

    test('can still be recorded', () {
      final group = fourFriends().repay(
        fromId: joId,
        toId: samId,
        amount: 2500,
      );

      expect(group.balanceByParticipantId, {
        alexId: 4000,
        samId: -500,
        joId: -1000,
        kimId: -2500,
      });
    });

    test('does not count the old amount of a repayment being edited', () {
      final group = friends()
          .spend('Lunch', {alexId: 2000}, {samId})
          .repay(fromId: samId, toId: alexId, amount: 2000);
      Overpayment? overpayment(int amount) => group.overpaymentOf(
        fromId: samId,
        toId: alexId,
        amount: amount,
        editedRepaymentId: 2,
      );

      expect(overpayment(2000), isNull);
      expect(overpayment(2001)!.extra, 1);
    });
  });

  group('starting balances', () {
    Group started([
      Map<int, int> startingBalanceByParticipantId = const {
        alexId: 5000,
        samId: -1000,
        joId: -4000,
      },
    ]) =>
        friends(currency: dollars)
            .setStartingBalances(startingBalanceByParticipantId);

    test('count in balances and suggested repayments', () {
      final group = started();

      expect(group.balanceByParticipantId, {
        alexId: 5000,
        samId: -1000,
        joId: -4000,
      });
      expect(group.suggestedRepayments, [
        (fromId: joId, toId: alexId, amount: 4000),
        (fromId: samId, toId: alexId, amount: 1000),
      ]);
    });

    test('are added to expenses and repayments', () {
      final group = started()
          .spend('Hotel', {samId: 3000})
          .repay(fromId: joId, toId: alexId, amount: 500);

      expect(group.balanceByParticipantId, {
        alexId: 3500,
        samId: 1000,
        joId: -4500,
      });
    });

    test('are not something that was paid or shared', () {
      expect(started().summaryOf(alexId), (paid: 0, share: 0, balance: 5000));
    });

    test('are paid back before a repayment is too much', () {
      expect(
        started().overpaymentOf(fromId: samId, toId: alexId, amount: 1500),
        (reason: OverpaymentReason.senderOwesLess, limit: 1000, extra: 500),
      );
    });

    test('do not change who is next for a leftover', () {
      final group = started().spend('Coffee', {alexId: 100});

      expect(group.expenses.single.shareByParticipantId, {
        alexId: 34,
        samId: 33,
        joId: 33,
      });
    });

    test('that do not add up to zero are refused', () {
      expect(
        () => started({alexId: 5000, samId: -1000, joId: -3999}),
        isRefused(RefusalReason.startingBalancesNotZero),
      );
    });

    test('of someone outside the group are refused', () {
      expect(
        () => started({alexId: 5000, 9: -5000}),
        isRefused(RefusalReason.unknownParticipant),
      );
    });

    test('above the largest amount are refused', () {
      expect(
        started({alexId: 99999999999999, samId: -99999999999999})
            .summaryOf(alexId)
            .balance,
        99999999999999,
      );
      expect(
        () => started({alexId: 100000000000000, samId: -100000000000000}),
        isRefused(RefusalReason.amountTooLarge, participantId: alexId),
      );
    });

    test('become zero for everyone left out', () {
      final group = started().setStartingBalances({samId: -10, joId: 10});

      expect(group.balanceByParticipantId, {alexId: 0, samId: -10, joId: 10});
    });

    test('stay with someone who gets a new name', () {
      final group = started().renameParticipants({samId: 'Samantha'});

      expect(group.participantWithId(samId).name, 'Samantha');
      expect(group.summaryOf(samId).balance, -1000);
    });

    test('keep someone in the group until they are zero', () {
      expect(
        () => started().deleteParticipant(samId),
        isRefused(RefusalReason.participantInUse),
      );
      expect(
        started().setStartingBalances({}).deleteParticipant(samId).namesInOrder,
        ['Alex', 'Jo'],
      );
    });

    group('in another currency', () {
      Map<int, int> converted(
        Map<int, int> startingBalanceByParticipantId, {
        ConversionRate? rate,
      }) =>
          started(startingBalanceByParticipantId)
              .changeCurrency(yen, rate: rate)
              .balanceByParticipantId;

      test('still add up to zero after rounding', () {
        expect(
          converted({alexId: 1002, samId: -501, joId: -501}, rate: rateOf(150)),
          {alexId: 1504, samId: -752, joId: -752},
        );
        expect(
          converted({alexId: -1002, samId: 501, joId: 501}, rate: rateOf(150)),
          {alexId: -1504, samId: 752, joId: 752},
        );
      });

      test('put the difference on the person who joined first on a tie', () {
        final group = friends(currency: dollars)
            .addParticipant('Kim')
            .addParticipant('Lee')
            .setStartingBalances({
              alexId: 501,
              samId: 501,
              joId: -334,
              kimId: -334,
              5: -334,
            })
            .changeCurrency(yen, rate: rateOf(150));

        expect(group.balanceByParticipantId, {
          alexId: 752,
          samId: 752,
          joId: -502,
          kimId: -501,
          5: -501,
        });
      });

      test('never move a tiny debt to the other side', () {
        expect(converted({alexId: 2, samId: -1, joId: -1}), {
          alexId: 2,
          samId: -1,
          joId: -1,
        });
      });

      test('keep the numbers at a rate of 1', () {
        expect(converted({alexId: 4500, joId: -4500}), {
          alexId: 45,
          samId: 0,
          joId: -45,
        });
      });

      test('are exact only if every balance keeps its value', () {
        expect(
          started({alexId: 4500, joId: -4500})
              .convertsExactly(yen, rateOf(150)),
          isTrue,
        );
        expect(
          started({alexId: 1002, samId: -501, joId: -501})
              .convertsExactly(yen, rateOf(150)),
          isFalse,
        );
      });

      test('are refused above the largest amount', () {
        expect(
          () => converted({
            alexId: 99999999999999,
            joId: -99999999999999,
          }, rate: rateOf(2)),
          isRefused(RefusalReason.amountTooLarge),
        );
      });
    });
  });

  group('an archived group', () {
    Group flat() =>
        friends(currency: dollars)
            .setStartingBalances({alexId: 5000, samId: -5000})
            .spend('Hotel', {samId: 3000})
            .repay(fromId: joId, toId: samId, amount: 500);

    test('keeps its balances and records', () {
      final group = flat().archive(on: friday);

      expect(flat().isArchived, isFalse);
      expect(group.isArchived, isTrue);
      expect(group.archivedOn, friday);
      expect(group.archiveNote, isEmpty);
      expect(group.balanceByParticipantId, flat().balanceByParticipantId);
      expect(group.labelsNewestFirst, ['', 'Hotel']);
    });

    test('can start with a note', () {
      final group = flat().archive(on: friday, note: ' Moved out ');

      expect(group.archivedOn, friday);
      expect(group.archiveNote, 'Moved out');
    });

    test('can have its note changed', () {
      final group = flat().archive(on: friday).changeArchiveNote(' Moved out ');

      expect(group.archiveNote, 'Moved out');
      expect(group.changeArchiveNote(' ').archiveNote, isEmpty);
      expect(
        () => flat().changeArchiveNote('Moved out'),
        isRefused(RefusalReason.groupNotArchived),
      );
    });

    test('forgets the date and the note when it is not archived anymore', () {
      final group = flat()
          .archive(on: friday)
          .changeArchiveNote('Moved out')
          .unarchive();

      expect(group.isArchived, isFalse);
      expect(group.archiveNote, isEmpty);
      expect(group.rename('House').name, 'House');
    });

    test('refuses every other change', () {
      final group = flat().archive(on: friday);
      final changes = <String, Group Function(Group group)>{
        'its name': (group) => group.rename('House'),
        'its currency': (group) => group.changeCurrency(yen),
        'a new participant': (group) => group.addParticipant('Kim'),
        'the name of a participant': (group) =>
            group.renameParticipants({samId: 'Samuel'}),
        'the participants it keeps': (group) =>
            group.keepParticipants({alexId: 'Alex', samId: 'Sam', joId: 'Joe'}),
        '"you"': (group) => group.chooseYou(joId),
        'its starting balances': (group) => group.setStartingBalances({}),
        'a new expense': (group) => group.spend('Taxi', {alexId: 900}),
        'an expense': (group) => group.editExpense(
          1,
          title: 'Hostel',
          date: friday,
          note: '',
          contributions: const [Contribution(payerId: samId, amount: 3000)],
          sharedByIds: everyoneIds,
        ),
        'a deleted expense': (group) => group.deleteExpense(1),
        'a new repayment': (group) =>
            group.repay(fromId: joId, toId: alexId, amount: 100),
        'a repayment': (group) =>
            group.changeRepayment(2, fromId: joId, toId: samId, amount: 600),
        'a deleted repayment': (group) => group.deleteRepayment(2),
        'the order of its records': (group) => group.moveRecord(1, toIndex: 0),
        'its archive date': (group) => group.archive(on: thursday),
      };

      for (final MapEntry(key: what, value: change) in changes.entries) {
        expect(
          () => change(group),
          isRefused(RefusalReason.groupArchived),
          reason: what,
        );
      }
    });

    test('refuses to lose a participant', () {
      final group = friends().archive(on: friday);

      expect(
        () => group.deleteParticipant(samId),
        isRefused(RefusalReason.groupArchived),
      );
    });
  });

  group('continuing without a participant', () {
    Group samOwes(int amount) =>
        friends(currency: dollars)
            .setStartingBalances({alexId: amount, samId: -amount, joId: 0});

    Group samIsNext(Group group) =>
        group.spend('Coffee', {alexId: 501, joId: 500}, {alexId, joId});

    Group joIsNext(Group group) =>
        samIsNext(group).spend('Tea', {samId: 501, joId: 500}, {samId, joId});

    for (final (name, group, shares, nextId) in [
      ('a debt', samOwes(1000), {alexId: -500, joId: -500}, alexId),
      ('what they are owed', samOwes(-1000), {alexId: 500, joId: 500}, alexId),
      ('a zero balance', samOwes(0), {alexId: 0, joId: 0}, alexId),
      (
        'a leftover on Alex’s turn',
        samOwes(1001),
        {alexId: -501, joId: -500},
        joId,
      ),
      (
        'a leftover on Jo’s turn',
        joIsNext(samOwes(1001)),
        {alexId: -500, joId: -501},
        alexId,
      ),
      (
        'a leftover on their own turn',
        samIsNext(samOwes(1001)),
        {alexId: -500, joId: -501},
        alexId,
      ),
    ]) {
      test('shares $name among the others', () {
        final shared = group.shareOfBalance(samId);

        expect(shared.shareByParticipantId, shares);
        expect(shared.nextForLeftoverId, nextId);
      });
    }

    test('starts a new group from the current balances', () {
      final flat = friends(currency: dollars)
          .rename('Flat')
          .chooseYou(alexId)
          .setStartingBalances({alexId: 5000, samId: -1000, joId: -4000})
          .spend('Groceries', {samId: 3000});
      final group = flat.continueWithout(samId, newGroupId: 7);

      expect(flat.balanceByParticipantId, {
        alexId: 4000,
        samId: 1000,
        joId: -5000,
      });
      expect(group.id, 7);
      expect(group.name, 'Flat');
      expect(group.currency, dollars);
      expect(group.youId, alexId);
      expect(group.namesInOrder, ['Alex', 'Jo']);
      expect(group.balanceByParticipantId, {alexId: 4500, joId: -4500});
      expect(group.hasRecords, isFalse);
      expect(group.isArchived, isFalse);
    });

    test('leaves nobody as “You” if they were “You”', () {
      final group = samOwes(1000)
          .chooseYou(samId)
          .continueWithout(samId, newGroupId: 7);

      expect(group.youId, isNull);
    });
  });

  group('deleting a participant', () {
    test('works for someone added by mistake', () {
      final group = roadTrip().addParticipant('Kim').deleteParticipant(kimId);

      expect(group.participants.map((participant) => participant.name), [
        'Alex',
        'Sam',
        'Jo',
      ]);
    });

    test('clears "you" only if it was them', () {
      final samIsYou = friends().chooseYou(samId);

      expect(samIsYou.deleteParticipant(samId).youId, isNull);
      expect(samIsYou.deleteParticipant(joId).youId, samId);
    });

    test('is refused if they paid for or share an expense', () {
      final group = friends().spend('Lunch', {alexId: 2000}, {samId});
      final inUse = isRefused(RefusalReason.participantInUse);

      expect(group.isInRecords(alexId), isTrue);
      expect(group.isInRecords(samId), isTrue);
      expect(group.isInRecords(joId), isFalse);
      expect(() => group.deleteParticipant(alexId), inUse);
      expect(() => group.deleteParticipant(samId), inUse);
    });

    test('is refused if they sent or received a repayment', () {
      final group = friends().repay(fromId: joId, toId: samId, amount: 100);
      final inUse = isRefused(RefusalReason.participantInUse);

      expect(() => group.deleteParticipant(joId), inUse);
      expect(() => group.deleteParticipant(samId), inUse);
    });

    test('passes their turn for a leftover to the next person', () {
      final group = friends()
          .spend('Lunch', {alexId: 1000}, {alexId, joId})
          .spend('Coffee', {alexId: 501}, {alexId, joId})
          .deleteParticipant(samId)
          .spend('Dinner', {alexId: 501}, {alexId, joId});

      expect(group.expenses.last.shareByParticipantId, {
        alexId: 250,
        joId: 251,
      });
    });

    test('passes the turn saved with an expense to the next person', () {
      final group = friends()
          .spend('Breakfast', {alexId: 501}, {alexId, joId})
          .spend('Lunch', {alexId: 1000}, {alexId, joId})
          .deleteParticipant(samId)
          .editExpense(
            2,
            title: 'Lunch',
            date: friday,
            note: '',
            contributions: const [Contribution(payerId: alexId, amount: 1001)],
            sharedByIds: {alexId, joId},
          );

      expect(group.expenses.last.shareByParticipantId, {
        alexId: 500,
        joId: 501,
      });
    });

    test('keeps later joiners out of a turn that was already passed on', () {
      const patId = 4;
      final kimIsNext = friends()
          .addParticipant('Kim')
          .spend('Breakfast', {alexId: 1000})
          .spend('Lunch', {alexId: 1000})
          .spend('Coffee', {alexId: 1000});
      final deletedBeforeDinner = kimIsNext.deleteParticipant(kimId).spend(
        'Dinner',
        {alexId: 1000},
      );
      final deletedAfterDinner = kimIsNext
          .spend('Dinner', {alexId: 1000})
          .deleteParticipant(kimId);

      for (final group in [deletedBeforeDinner, deletedAfterDinner]) {
        final withPat = group
            .addParticipant('Pat')
            .editExpense(
              4,
              title: 'Dinner',
              date: friday,
              note: '',
              contributions: const [
                Contribution(payerId: alexId, amount: 1001),
              ],
              sharedByIds: {alexId, samId, joId, patId},
            );

        expect(withPat.expenses.last.shareByParticipantId, {
          alexId: 251,
          samId: 250,
          joId: 250,
          patId: 250,
        });
      }
    });

    test('starts the leftover turns again once everyone is deleted', () {
      final group = friends()
          .spend('Breakfast', {alexId: 1000})
          .spend('Lunch', {alexId: 1000})
          .deleteExpense(1)
          .deleteExpense(2)
          .deleteParticipant(alexId)
          .deleteParticipant(samId)
          .deleteParticipant(joId)
          .addParticipant('Alex')
          .addParticipant('Sam')
          .addParticipant('Jo')
          .spend('Dinner', {alexId: 1000});

      expect(group.expenses.single.shareByParticipantId, {
        alexId: 334,
        samId: 333,
        joId: 333,
      });
    });
  });
}
