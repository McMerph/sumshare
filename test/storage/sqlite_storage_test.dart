import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite_async/sqlite_async.dart';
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
