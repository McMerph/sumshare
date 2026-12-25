import 'package:sqlite_async/native.dart';
import 'package:sqlite_async/sqlite_async.dart';

import '../domain/group.dart';
import '../domain/participant.dart';
import 'storage.dart';
import 'migrations.dart';

class SqliteStorage implements Storage {
  SqliteStorage._(this._database);

  static Future<SqliteStorage> open(String path) async {
    final database = SqliteDatabase.withFactory(_OpenFactory(path: path));
    try {
      await migrations.migrate(database);
    } on MigrationError {
      await database.close();
      throw const SavedByNewerVersionException();
    } catch (_) {
      await database.close();
      rethrow;
    }
    return SqliteStorage._(database);
  }

  final SqliteDatabase _database;

  @override
  Future<List<Group>> loadGroups() => _database.readTransaction((
    transaction,
  ) async {
    final groupRows = await transaction.getAll(
      'SELECT id, name, currency_code, decimal_places, you_id '
      'FROM groups ORDER BY id DESC',
    );
    final participantRows = await transaction.getAll(
      'SELECT group_id, id, name FROM participants ORDER BY group_id, id',
    );
    final participantsByGroupId = <int, List<Participant>>{};
    for (final row in participantRows) {
      participantsByGroupId
          .putIfAbsent(row['group_id'] as int, () => [])
          .add(Participant(id: row['id'] as int, name: row['name'] as String));
    }
    return [
      for (final row in groupRows)
        Group(
          id: row['id'] as int,
          name: row['name'] as String,
          currency: (
            code: row['currency_code'] as String?,
            decimalPlaces: row['decimal_places'] as int,
          ),
          youId: row['you_id'] as int?,
          participants: List.unmodifiable(
            participantsByGroupId[row['id']] ?? const <Participant>[],
          ),
        ),
    ];
  });

  @override
  Future<void> saveGroup(Group group) => _database.writeTransaction((
    transaction,
  ) async {
    await transaction.execute('DELETE FROM groups WHERE id = ?', [group.id]);
    await transaction.execute(
      'INSERT INTO groups (id, name, currency_code, decimal_places, you_id) '
      'VALUES (?, ?, ?, ?, ?)',
      [
        group.id,
        group.name,
        group.currency.code,
        group.currency.decimalPlaces,
        group.youId,
      ],
    );
    await transaction.executeBatch(
      'INSERT INTO participants (group_id, id, name) VALUES (?, ?, ?)',
      [
        for (final participant in group.participants)
          [group.id, participant.id, participant.name],
      ],
    );
  });

  @override
  Future<String?> loadLanguage() async {
    final row = await _database.get('SELECT language FROM settings');
    return row['language'] as String?;
  }

  @override
  Future<void> saveLanguage(String? language) =>
      _database.execute('UPDATE settings SET language = ?', [language]);

  Future<void> close() => _database.close();
}

final class _OpenFactory extends NativeSqliteOpenFactory {
  _OpenFactory({required super.path});

  @override
  List<String> pragmaStatements(SqliteOpenOptions options) => [
    ...super.pragmaStatements(options),
    'PRAGMA foreign_keys = ON',
  ];
}
