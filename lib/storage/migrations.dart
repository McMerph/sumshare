import 'package:sqlite_async/sqlite_async.dart';

final migrations = SqliteMigrations()
  ..add(
    SqliteMigration(1, (transaction) async {
      // The key to participants is checked at the end of the transaction,
      // because a group is saved before its participants.
      await transaction.execute('''
        CREATE TABLE groups (
          id INTEGER PRIMARY KEY,
          name TEXT NOT NULL,
          currency TEXT,
          decimals INTEGER NOT NULL,
          you_id INTEGER,
          FOREIGN KEY (id, you_id) REFERENCES participants (group_id, id)
            DEFERRABLE INITIALLY DEFERRED
        ) STRICT
      ''');
      await transaction.execute('''
        CREATE TABLE participants (
          group_id INTEGER NOT NULL REFERENCES groups (id) ON DELETE CASCADE,
          id INTEGER NOT NULL,
          name TEXT NOT NULL,
          PRIMARY KEY (group_id, id)
        ) STRICT, WITHOUT ROWID
      ''');
    }),
  )
  ..add(
    SqliteMigration(2, (transaction) async {
      await transaction.execute(
        'ALTER TABLE groups RENAME COLUMN currency TO currency_code',
      );
      await transaction.execute(
        'ALTER TABLE groups RENAME COLUMN decimals TO decimal_places',
      );
      await transaction.execute('CREATE TABLE settings (language TEXT) STRICT');
      await transaction.execute('INSERT INTO settings DEFAULT VALUES');
    }),
  );
