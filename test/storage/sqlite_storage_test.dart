import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite_async/sqlite_async.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/conversion_rate.dart';
import 'package:sumshare/domain/group_record.dart';
import 'package:sumshare/domain/group.dart';
import 'package:sumshare/storage/migrations.dart';
import 'package:sumshare/storage/sqlite_storage.dart';
import 'package:sumshare/storage/storage.dart';

void main() {
  late Directory folder;
  late SqliteStorage storage;

  Future<SqliteStorage> open() =>
      SqliteStorage.open(path.join(folder.path, 'sumshare.db'));

  Future<List<Group>> loadAfterRestart() async {
    await storage.close();
    storage = await open();
    return storage.loadGroups();
  }

  Future<Map<String, List<Map<String, Object?>>>> allRowsByTable() async {
    final database = SqliteDatabase(
      path: path.join(folder.path, 'sumshare.db'),
    );
    final tables = await database.getAll(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final rowsByTable = {
      for (final table in tables)
        table['name'] as String: await database.getAll(
          'SELECT * FROM ${table['name']}',
        ),
    };
    await database.close();
    return rowsByTable;
  }

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('sumshare_test');
    storage = await open();
  });

  tearDown(() async {
    await storage.close();
    await folder.delete(recursive: true);
  });

  test('there are no groups at first', () async {
    expect(await storage.loadGroups(), isEmpty);
  });

  test('a group survives a restart', () async {
    await storage.saveGroup(
      Group.create(
            id: 1,
            name: 'Road trip',
            currency: (code: 'JPY', decimalPlaces: 0),
          )
          .addParticipant('Sam')
          .addParticipant('Alex')
          .addParticipant('Jo')
          .chooseYou(2),
    );

    final group = (await loadAfterRestart()).single;

    expect(group.id, 1);
    expect(group.name, 'Road trip');
    expect(group.currency, (code: 'JPY', decimalPlaces: 0));
    expect(group.youId, 2);
    expect(
      group.participants.map(
        (participant) => (participant.id, participant.name),
      ),
      [(1, 'Sam'), (2, 'Alex'), (3, 'Jo')],
    );
  });

  test(
    'a group without a currency, participants, or "you" survives a restart',
    () async {
      await storage.saveGroup(Group.create(id: 1, name: 'Card game'));

      final group = (await loadAfterRestart()).single;

      expect(group.currency, (code: null, decimalPlaces: 2));
      expect(group.youId, isNull);
      expect(group.participants, isEmpty);
    },
  );

  test(
    'each group keeps its own participants, and the newest group comes first',
    () async {
      await storage.saveGroup(
        Group.create(id: 1, name: 'Road trip').addParticipant('Alex'),
      );
      await storage.saveGroup(
        Group.create(id: 2, name: 'Flat').addParticipant('Robin'),
      );

      final groups = await loadAfterRestart();

      expect(
        groups.map((group) => (group.name, group.participants.single.name)),
        [('Flat', 'Robin'), ('Road trip', 'Alex')],
      );
    },
  );

  test('saving a group again replaces it', () async {
    final group = Group.create(
      id: 1,
      name: 'Road trip',
    ).addParticipant('Alex').addParticipant('Sam').chooseYou(2);
    await storage.saveGroup(group);
    await storage.saveGroup(
      group
          .rename('Summer trip')
          .changeCurrency((code: 'JPY', decimalPlaces: 0))
          .chooseYou(null)
          .deleteParticipant(1)
          .renameParticipants({2: 'Samuel'})
          .addParticipant('Jo'),
    );

    final saved = (await loadAfterRestart()).single;

    expect(saved.name, 'Summer trip');
    expect(saved.currency, (code: 'JPY', decimalPlaces: 0));
    expect(saved.youId, isNull);
    expect(saved.participants.map((participant) => participant.name), [
      'Samuel',
      'Jo',
    ]);
  });

  test('an archived group survives a restart', () async {
    final group = Group.create(id: 1, name: 'Flat')
        .addParticipant('Alex')
        .archive(on: CalendarDate(2026, 12, 27))
        .changeArchiveNote('Sam moved out');
    await storage.saveGroup(group);

    final saved = (await loadAfterRestart()).single;

    expect(saved.archivedOn, CalendarDate(2026, 12, 27));
    expect(saved.archiveNote, 'Sam moved out');

    await storage.saveGroup(saved.unarchive());

    final unarchived = (await loadAfterRestart()).single;

    expect(unarchived.isArchived, isFalse);
    expect(unarchived.archiveNote, isEmpty);
  });

  group('two groups', () {
    final old = Group.create(id: 1, name: 'Flat').addParticipant('Alex');
    final continued = Group.create(id: 2, name: 'Flat').addParticipant('Jo');

    test('are saved together', () async {
      await storage.saveGroup(old);
      await storage.saveGroups([
        continued,
        old.archive(on: CalendarDate(2026, 12, 27)),
      ]);

      final groups = await loadAfterRestart();

      expect(groups.map((group) => (group.id, group.isArchived)), [
        (2, false),
        (1, true),
      ]);
    });

    test('are both left as they were if one cannot be saved', () async {
      await storage.saveGroup(old);
      const unknownPayerId = 9;
      final broken = Group(
        id: 1,
        name: 'House',
        participants: old.participants,
        expenses: [
          Expense(
            id: 1,
            title: 'Hotel',
            date: CalendarDate(2026, 12, 25),
            position: 1,
            note: '',
            contributions: const [
              Contribution(payerId: unknownPayerId, amount: 100),
            ],
            shareByParticipantId: const {1: 100},
            firstForLeftoverId: 1,
            nextForLeftoverId: 1,
          ),
        ],
      );

      await expectLater(
        storage.saveGroups([continued, broken]),
        throwsA(isA<Exception>()),
      );

      final groups = await loadAfterRestart();

      expect(groups.map((group) => group.name), ['Flat']);
      expect(groups.single.id, 1);
    });
  });

  test('starting balances survive a restart', () async {
    await storage.saveGroup(
      Group.create(id: 1, name: 'Flat')
          .addParticipant('Alex')
          .addParticipant('Sam')
          .setStartingBalances({1: 5000, 2: -5000}),
    );

    final group = (await loadAfterRestart()).single;

    expect(group.balanceByParticipantId, {1: 5000, 2: -5000});
  });

  test('a failed save leaves the saved group as it was', () async {
    await storage.saveGroup(
      Group.create(id: 1, name: 'Road trip').addParticipant('Alex'),
    );
    const youAreNobody = Group(id: 1, name: 'Broken', youId: 9);

    await expectLater(storage.saveGroup(youAreNobody), throwsException);
    final group = (await loadAfterRestart()).single;

    expect(group.name, 'Road trip');
    expect(group.participants.single.name, 'Alex');
  });

  group('expenses', () {
    const alexId = 1, samId = 2, joId = 3;

    Group friends(int id) => Group.create(
      id: id,
      name: 'Road trip',
    ).addParticipant('Alex').addParticipant('Sam').addParticipant('Jo');

    Group spend(
      Group group,
      String title,
      int amount, {
      Set<int> sharedByIds = const {alexId, samId, joId},
    }) => group.addExpense(
      title: title,
      date: CalendarDate(2026, 12, 25),
      contributions: [Contribution(payerId: alexId, amount: amount)],
      sharedByIds: sharedByIds,
    );

    test('survive a restart with everything about them', () async {
      final hotelOnly = friends(1).addExpense(
        title: 'Hotel',
        date: CalendarDate(2026, 2, 3),
        note: r'Sam paid $20 cash, $10 by card',
        contributions: const [
          Contribution(payerId: alexId, amount: 6000),
          Contribution(payerId: samId, amount: 3000),
        ],
        sharedByIds: {samId, joId},
      );
      await storage.saveGroup(spend(hotelOnly, 'Lunch', 1000));

      final group = (await loadAfterRestart()).single;
      final hotel = group.expenses.first;

      expect(group.expenses.map((expense) => expense.title), [
        'Hotel',
        'Lunch',
      ]);
      expect(hotel.id, 1);
      expect(hotel.date, CalendarDate(2026, 2, 3));
      expect(hotel.note, r'Sam paid $20 cash, $10 by card');
      expect(
        hotel.contributions.map(
          (contribution) => (contribution.payerId, contribution.amount),
        ),
        [(alexId, 6000), (samId, 3000)],
      );
      expect(hotel.shareByParticipantId, {samId: 4500, joId: 4500});
      expect(group.balanceByParticipantId, {
        alexId: 6666,
        samId: -1833,
        joId: -4833,
      });
    });

    test('keep their order within a day after a restart', () async {
      final group = spend(spend(friends(1), 'Breakfast', 900), 'Lunch', 900);
      await storage.saveGroup(group.moveRecord(1, toIndex: 0));

      final saved = (await loadAfterRestart()).single;

      expect(saved.recordsNewestFirst.map((record) => record.id), [1, 2]);
    });

    test('keep their shares and the next leftover turn', () async {
      var group = spend(friends(1), 'Breakfast', 1000);
      group = spend(group, 'Lunch', 1000);
      group = spend(group, 'Coffee', 501, sharedByIds: {alexId, samId});
      await storage.saveGroup(group);

      final saved = spend((await loadAfterRestart()).single, 'Dinner', 1000);

      expect(saved.expenses.map((expense) => expense.shareByParticipantId), [
        {alexId: 334, samId: 333, joId: 333},
        {alexId: 333, samId: 334, joId: 333},
        {alexId: 251, samId: 250},
        {alexId: 333, samId: 334, joId: 333},
      ]);
    });

    test('belong to their own group', () async {
      await storage.saveGroup(spend(friends(1), 'Hotel', 9000));
      await storage.saveGroup(spend(friends(2), 'Internet', 3000));
      await storage.saveGroup(friends(3));

      final groups = await loadAfterRestart();

      expect(
        groups.map((group) => group.expenses.map((expense) => expense.total)),
        [
          <int>[],
          [3000],
          [9000],
        ],
      );
    });

    test('are gone from the saved group once they are deleted', () async {
      final group = spend(spend(friends(1), 'Breakfast', 900), 'Lunch', 1500);
      await storage.saveGroup(group);
      await storage.saveGroup(group.deleteExpense(1));

      final saved = (await loadAfterRestart()).single;

      expect(saved.expenses.single.title, 'Lunch');
      expect(saved.expenses.single.shareByParticipantId, {
        alexId: 500,
        samId: 500,
        joId: 500,
      });
    });
  });

  group('repayments', () {
    const alexId = 1, samId = 2, joId = 3;
    final friday = CalendarDate(2026, 12, 25);

    Group roadTrip(int id) => Group.create(id: id, name: 'Road trip')
        .addParticipant('Alex')
        .addParticipant('Sam')
        .addParticipant('Jo')
        .addExpense(
          title: 'Hotel',
          date: friday,
          contributions: const [Contribution(payerId: alexId, amount: 9000)],
          sharedByIds: {alexId, samId, joId},
        );

    test('survive a restart with everything about them', () async {
      await storage.saveGroup(
        roadTrip(1).addRepayment(
          fromId: joId,
          toId: alexId,
          amount: 2500,
          date: CalendarDate(2026, 2, 3),
          note: 'Cash at the airport',
        ),
      );

      final group = (await loadAfterRestart()).single;
      final repayment = group.repayments.single;

      expect(repayment.id, 2);
      expect(repayment.fromId, joId);
      expect(repayment.toId, alexId);
      expect(repayment.amount, 2500);
      expect(repayment.date, CalendarDate(2026, 2, 3));
      expect(repayment.note, 'Cash at the airport');
      expect(group.balanceByParticipantId, {
        alexId: 3500,
        samId: -3000,
        joId: -500,
      });
    });

    test('keep their place among the expenses of a day', () async {
      final group = roadTrip(1)
          .addRepayment(fromId: joId, toId: alexId, amount: 1000, date: friday)
          .addRepayment(fromId: samId, toId: alexId, amount: 500, date: friday)
          .moveRecord(1, toIndex: 1);
      await storage.saveGroup(group);

      final saved = (await loadAfterRestart()).single;

      expect(saved.recordsNewestFirst.map((record) => record.id), [3, 1, 2]);
    });

    test('belong to their own group and are gone once deleted', () async {
      Group withRepayment(int groupId, int amount) => roadTrip(
        groupId,
      ).addRepayment(fromId: joId, toId: alexId, amount: amount, date: friday);
      await storage.saveGroup(withRepayment(1, 1000));
      await storage.saveGroup(withRepayment(2, 2000));
      await storage.saveGroup(withRepayment(3, 3000));
      await storage.saveGroup(withRepayment(3, 3000).deleteRepayment(2));

      final groups = await loadAfterRestart();

      expect(
        groups.map(
          (group) => group.repayments.map((repayment) => repayment.amount),
        ),
        [
          <int>[],
          [2000],
          [1000],
        ],
      );
    });
  });

  test(
    'deleting a group leaves no trace of it and changes nothing else',
    () async {
      Group groupWithEverything(int groupId) =>
          Group.create(id: groupId, name: 'Trip')
              .addParticipant('Alex')
              .addParticipant('Sam')
              .chooseYou(1)
              .addExpense(
                title: 'Hotel',
                date: CalendarDate(2026, 12, 25),
                contributions: const [Contribution(payerId: 1, amount: 9000)],
                sharedByIds: {1, 2},
              )
              .addRepayment(
                fromId: 2,
                toId: 1,
                amount: 1000,
                date: CalendarDate(2026, 12, 25),
              );
      await storage.saveLanguage('en');
      await storage.saveGroup(groupWithEverything(1));
      await storage.saveGroup(groupWithEverything(3));
      final rowsWithoutSecondGroup = await allRowsByTable();
      await storage.saveGroup(groupWithEverything(2));

      await storage.deleteGroup(2);
      final groups = await loadAfterRestart();

      expect(groups.map((group) => group.id), [3, 1]);
      expect(await allRowsByTable(), rowsWithoutSecondGroup);
    },
  );

  group('changing the currency', () {
    const dollars = (code: 'USD', decimalPlaces: 2);
    const yen = (code: 'JPY', decimalPlaces: 0);
    final rate = ConversionRate(BigInt.from(150), BigInt.one);

    Group trip(int id) => Group.create(id: id, name: 'Trip', currency: dollars)
        .addParticipant('Alex')
        .addParticipant('Sam')
        .addParticipant('Jo')
        .chooseYou(1)
        .addExpense(
          title: 'Taxi',
          date: CalendarDate(2026, 12, 25),
          contributions: const [
            Contribution(payerId: 1, amount: 1000),
            Contribution(payerId: 2, amount: 51),
          ],
          sharedByIds: {1, 2, 3},
        )
        .addRepayment(
          fromId: 3,
          toId: 1,
          amount: 200,
          date: CalendarDate(2026, 12, 25),
        );

    test(
      'survives a restart and leaves the other groups as they were',
      () async {
        await storage.saveGroup(trip(1));
        await storage.saveGroup(trip(3));
        final rowsOfOthers = await allRowsByTable();
        await storage.saveGroup(trip(2));

        await storage.saveGroup(trip(2).changeCurrency(yen, rate: rate));
        final converted = (await loadAfterRestart())[1];

        expect(converted.currency, yen);
        expect(
          converted.expenses.single.contributions.map(
            (contribution) => contribution.amount,
          ),
          [1500, 77],
        );
        expect(converted.expenses.single.shareByParticipantId, {
          1: 526,
          2: 526,
          3: 525,
        });
        expect(converted.repayments.single.amount, 300);
        expect(converted.balanceByParticipantId, {1: 674, 2: -449, 3: -225});

        await storage.deleteGroup(2);

        expect(await allRowsByTable(), rowsOfOthers);
      },
    );

    test('changes nothing if the last amount can not be saved', () async {
      await storage.saveGroup(trip(1));
      await storage.saveGroup(trip(2));
      final database = SqliteDatabase(
        path: path.join(folder.path, 'sumshare.db'),
      );
      await database.execute('''
        CREATE TRIGGER broken BEFORE INSERT ON repayments
        BEGIN SELECT RAISE(ABORT, 'broken'); END
      ''');
      await database.close();
      final rowsBefore = await allRowsByTable();

      await expectLater(
        storage.saveGroup(trip(1).changeCurrency(yen, rate: rate)),
        throwsException,
      );
      await loadAfterRestart();

      expect(await allRowsByTable(), rowsBefore);
    });
  });

  test('no language is chosen at first', () async {
    expect(await storage.loadLanguage(), isNull);
  });

  test('a chosen language survives a restart and can be cleared', () async {
    await storage.saveLanguage('en');
    await loadAfterRestart();

    expect(await storage.loadLanguage(), 'en');

    await storage.saveLanguage(null);
    await loadAfterRestart();

    expect(await storage.loadLanguage(), isNull);
  });

  test('a database from the first version keeps its groups', () async {
    final file = path.join(folder.path, 'first_version.db');
    final database = SqliteDatabase(path: file);
    final firstVersion = SqliteMigrations()..add(migrations.migrations.first);
    await firstVersion.migrate(database);
    await database.execute(
      "INSERT INTO groups (id, name, currency, decimals) VALUES (1, 'Road trip', 'JPY', 0)",
    );
    await database.execute(
      "INSERT INTO participants (group_id, id, name) VALUES (1, 1, 'Alex')",
    );
    await database.execute('UPDATE groups SET you_id = 1');
    await database.close();

    final updated = await SqliteStorage.open(file);
    addTearDown(updated.close);
    final group = (await updated.loadGroups()).single;

    expect(group.name, 'Road trip');
    expect(group.currency, (code: 'JPY', decimalPlaces: 0));
    expect(group.you!.name, 'Alex');
  });

  test('a database without expenses keeps its groups and settings', () async {
    final file = path.join(folder.path, 'second_version.db');
    final database = SqliteDatabase(path: file);
    final secondVersion = SqliteMigrations();
    migrations.migrations.take(2).forEach(secondVersion.add);
    await secondVersion.migrate(database);
    await database.execute(
      "INSERT INTO groups (id, name, currency_code, decimal_places) VALUES (1, 'Road trip', 'JPY', 0)",
    );
    await database.execute(
      "INSERT INTO participants (group_id, id, name) VALUES (1, 1, 'Alex'), (1, 2, 'Sam')",
    );
    await database.execute('UPDATE groups SET you_id = 2');
    await database.execute("UPDATE settings SET language = 'en'");
    await database.close();

    final updated = await SqliteStorage.open(file);
    addTearDown(updated.close);
    final group = (await updated.loadGroups()).single;

    expect(group.name, 'Road trip');
    expect(group.currency, (code: 'JPY', decimalPlaces: 0));
    expect(group.participants.map((participant) => participant.name), [
      'Alex',
      'Sam',
    ]);
    expect(group.you!.name, 'Sam');
    expect(group.expenses, isEmpty);
    expect(await updated.loadLanguage(), 'en');
  });

  test('a database without repayments keeps its expenses', () async {
    final file = path.join(folder.path, 'third_version.db');
    final database = SqliteDatabase(path: file);
    final thirdVersion = SqliteMigrations();
    migrations.migrations.take(3).forEach(thirdVersion.add);
    await thirdVersion.migrate(database);
    await database.execute(
      "INSERT INTO groups (id, name, currency_code, decimal_places) VALUES (1, 'Road trip', 'USD', 2)",
    );
    await database.execute(
      "INSERT INTO participants (group_id, id, name) VALUES (1, 1, 'Alex'), (1, 2, 'Sam')",
    );
    await database.execute(
      "INSERT INTO expenses VALUES (1, 1, 'Hotel', '2026-12-25', 1, 'Two nights', 1, 1)",
    );
    await database.execute('INSERT INTO contributions VALUES (1, 1, 1, 9000)');
    await database.execute(
      'INSERT INTO shares VALUES (1, 1, 1, 4500), (1, 1, 2, 4500)',
    );
    await database.close();

    final updated = await SqliteStorage.open(file);
    addTearDown(updated.close);
    final group = (await updated.loadGroups()).single;

    expect(group.expenses.single.title, 'Hotel');
    expect(group.expenses.single.note, 'Two nights');
    expect(group.balanceByParticipantId, {1: 4500, 2: -4500});
    expect(group.repayments, isEmpty);
  });

  test('a database without starting balances keeps its groups', () async {
    final file = path.join(folder.path, 'fourth_version.db');
    final database = SqliteDatabase(path: file);
    final fourthVersion = SqliteMigrations();
    migrations.migrations.take(4).forEach(fourthVersion.add);
    await fourthVersion.migrate(database);
    await database.execute(
      "INSERT INTO groups (id, name, currency_code, decimal_places) VALUES (1, 'Road trip', 'USD', 2)",
    );
    await database.execute(
      "INSERT INTO participants (group_id, id, name) VALUES (1, 1, 'Alex'), (1, 2, 'Sam')",
    );
    await database.execute(
      "INSERT INTO expenses VALUES (1, 1, 'Hotel', '2026-12-25', 1, '', 1, 1)",
    );
    await database.execute('INSERT INTO contributions VALUES (1, 1, 1, 9000)');
    await database.execute(
      'INSERT INTO shares VALUES (1, 1, 1, 4500), (1, 1, 2, 4500)',
    );
    await database.execute(
      "INSERT INTO repayments VALUES (1, 2, 2, 1, 1500, '2026-12-26', 1, 'Cash')",
    );
    await database.close();

    final updated = await SqliteStorage.open(file);
    addTearDown(updated.close);
    final group = (await updated.loadGroups()).single;

    expect(group.expenses.single.title, 'Hotel');
    expect(group.repayments.single.note, 'Cash');
    expect(group.balanceByParticipantId, {1: 3000, 2: -3000});
  });

  test(
    'a database from a newer version is refused and left as it was',
    () async {
      final file = path.join(folder.path, 'newer_version.db');
      final database = SqliteDatabase(path: file);
      addTearDown(database.close);
      final newerVersion = SqliteMigrations()
        ..add(
          SqliteMigration(
            migrations.migrations.last.toVersion + 1,
            (transaction) => transaction.execute('CREATE TABLE future (id)'),
          ),
        );
      await newerVersion.migrate(database);

      await expectLater(
        SqliteStorage.open(file),
        throwsA(isA<SavedByNewerVersionException>()),
      );
      expect(await database.getAll('SELECT id FROM future'), isEmpty);
    },
  );
}
