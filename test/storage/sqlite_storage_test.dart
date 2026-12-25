import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite_async/sqlite_async.dart';
import 'package:sumshare/domain/calendar_date.dart';
import 'package:sumshare/domain/expense.dart';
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
    ).addParticipant('Alex').addParticipant('Sam');
    await storage.saveGroup(group);
    await storage.saveGroup(group.deleteParticipant(1).addParticipant('Jo'));

    final saved = (await loadAfterRestart()).single;

    expect(saved.participants.map((participant) => participant.name), [
      'Sam',
      'Jo',
    ]);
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
      Group moveBreakfast(Group group, CalendarDate date) => group.editExpense(
        1,
        title: 'Breakfast',
        date: date,
        note: '',
        contributions: const [Contribution(payerId: alexId, amount: 900)],
        sharedByIds: const {alexId, samId, joId},
      );
      final breakfastOnTop = moveBreakfast(
        moveBreakfast(group, CalendarDate(2026, 12, 24)),
        CalendarDate(2026, 12, 25),
      );
      await storage.saveGroup(breakfastOnTop);

      final saved = (await loadAfterRestart()).single;

      expect(saved.expensesNewestFirst.map((expense) => expense.title), [
        'Breakfast',
        'Lunch',
      ]);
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

  test('no language is chosen at first', () async {
    expect(await storage.loadLanguage(), isNull);
  });

  test('a chosen language survives a restart and can be cleared', () async {
    await storage.saveLanguage('ru');
    await loadAfterRestart();

    expect(await storage.loadLanguage(), 'ru');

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
    await database.execute("UPDATE settings SET language = 'ru'");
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
    expect(await updated.loadLanguage(), 'ru');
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
