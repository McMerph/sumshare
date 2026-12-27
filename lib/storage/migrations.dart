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
  )
  ..add(
    SqliteMigration(3, (transaction) async {
      await transaction.execute('''
        CREATE TABLE expenses (
          group_id INTEGER NOT NULL REFERENCES groups (id) ON DELETE CASCADE,
          id INTEGER NOT NULL,
          title TEXT NOT NULL,
          date TEXT NOT NULL,
          position INTEGER NOT NULL,
          note TEXT NOT NULL,
          first_for_leftover_id INTEGER NOT NULL,
          next_for_leftover_id INTEGER NOT NULL,
          PRIMARY KEY (group_id, id),
          FOREIGN KEY (group_id, first_for_leftover_id)
            REFERENCES participants (group_id, id),
          FOREIGN KEY (group_id, next_for_leftover_id)
            REFERENCES participants (group_id, id)
        ) STRICT, WITHOUT ROWID
      ''');
      await transaction.execute('''
        CREATE TABLE contributions (
          group_id INTEGER NOT NULL,
          expense_id INTEGER NOT NULL,
          payer_id INTEGER NOT NULL,
          amount INTEGER NOT NULL,
          PRIMARY KEY (group_id, expense_id, payer_id),
          FOREIGN KEY (group_id, expense_id)
            REFERENCES expenses (group_id, id) ON DELETE CASCADE,
          FOREIGN KEY (group_id, payer_id)
            REFERENCES participants (group_id, id)
        ) STRICT, WITHOUT ROWID
      ''');
      await transaction.execute('''
        CREATE TABLE shares (
          group_id INTEGER NOT NULL,
          expense_id INTEGER NOT NULL,
          participant_id INTEGER NOT NULL,
          amount INTEGER NOT NULL,
          PRIMARY KEY (group_id, expense_id, participant_id),
          FOREIGN KEY (group_id, expense_id)
            REFERENCES expenses (group_id, id) ON DELETE CASCADE,
          FOREIGN KEY (group_id, participant_id)
            REFERENCES participants (group_id, id)
        ) STRICT, WITHOUT ROWID
      ''');
    }),
  )
  ..add(
    SqliteMigration(4, (transaction) async {
      await transaction.execute('''
        CREATE TABLE repayments (
          group_id INTEGER NOT NULL REFERENCES groups (id) ON DELETE CASCADE,
          id INTEGER NOT NULL,
          from_id INTEGER NOT NULL,
          to_id INTEGER NOT NULL,
          amount INTEGER NOT NULL,
          date TEXT NOT NULL,
          position INTEGER NOT NULL,
          note TEXT NOT NULL,
          PRIMARY KEY (group_id, id),
          FOREIGN KEY (group_id, from_id)
            REFERENCES participants (group_id, id),
          FOREIGN KEY (group_id, to_id)
            REFERENCES participants (group_id, id)
        ) STRICT, WITHOUT ROWID
      ''');
    }),
  )
  ..add(
    SqliteMigration(5, (transaction) async {
      await transaction.execute(
        'ALTER TABLE participants '
        'ADD COLUMN starting_balance INTEGER NOT NULL DEFAULT 0',
      );
      await transaction.execute(
        'ALTER TABLE groups ADD COLUMN archived_on TEXT',
      );
      await transaction.execute(
        "ALTER TABLE groups ADD COLUMN archive_note TEXT NOT NULL DEFAULT ''",
      );
    }),
  );
