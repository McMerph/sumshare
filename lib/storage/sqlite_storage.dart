import 'package:collection/collection.dart';
import 'package:sqlite_async/native.dart';
import 'package:sqlite_async/sqlite_async.dart';

import '../domain/calendar_date.dart';
import '../domain/group.dart';
import '../domain/group_record.dart';
import '../domain/participant.dart';
import 'migrations.dart';
import 'storage.dart';

typedef _Row = Map<String, Object?>;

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
      'SELECT id, name, currency_code, decimal_places, you_id, '
      'archived_on, archive_note '
      'FROM groups ORDER BY id DESC',
    );
    final participantRows = await transaction.getAll(
      'SELECT group_id, id, name, starting_balance '
      'FROM participants ORDER BY group_id, id',
    );
    final expenseRows = await transaction.getAll(
      'SELECT group_id, id, title, date, position, note, '
      'first_for_leftover_id, next_for_leftover_id '
      'FROM expenses ORDER BY group_id, id',
    );
    final contributionRows = await transaction.getAll(
      'SELECT group_id, expense_id, payer_id, amount '
      'FROM contributions ORDER BY group_id, expense_id, payer_id',
    );
    final shareRows = await transaction.getAll(
      'SELECT group_id, expense_id, participant_id, amount '
      'FROM shares ORDER BY group_id, expense_id, participant_id',
    );
    final repaymentRows = await transaction.getAll(
      'SELECT group_id, id, from_id, to_id, amount, date, position, note '
      'FROM repayments ORDER BY group_id, id',
    );

    final participantRowsByGroupId = participantRows.groupListsBy(_groupId);
    final expenseRowsByGroupId = expenseRows.groupListsBy(_groupId);
    final repaymentRowsByGroupId = repaymentRows.groupListsBy(_groupId);
    final contributionRowsByExpenseKey = contributionRows.groupListsBy(
      _expenseKey,
    );
    final shareRowsByExpenseKey = shareRows.groupListsBy(_expenseKey);

    Expense expenseFrom(_Row row) {
      final expenseKey = (row['group_id'] as int, row['id'] as int);
      return Expense(
        id: row['id'] as int,
        title: row['title'] as String,
        date: CalendarDate.parse(row['date'] as String),
        position: row['position'] as int,
        note: row['note'] as String,
        contributions: [
          for (final row in contributionRowsByExpenseKey[expenseKey]!)
            Contribution(
              payerId: row['payer_id'] as int,
              amount: row['amount'] as int,
            ),
        ],
        shareByParticipantId: {
          for (final row in shareRowsByExpenseKey[expenseKey]!)
            row['participant_id'] as int: row['amount'] as int,
        },
        firstForLeftoverId: row['first_for_leftover_id'] as int,
        nextForLeftoverId: row['next_for_leftover_id'] as int,
      );
    }

    Repayment repaymentFrom(_Row row) => Repayment(
      id: row['id'] as int,
      fromId: row['from_id'] as int,
      toId: row['to_id'] as int,
      amount: row['amount'] as int,
      date: CalendarDate.parse(row['date'] as String),
      position: row['position'] as int,
      note: row['note'] as String,
    );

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
          archivedOn: switch (row['archived_on'] as String?) {
            null => null,
            final date => CalendarDate.parse(date),
          },
          archiveNote: row['archive_note'] as String,
          participants: List.unmodifiable([
            for (final row in participantRowsByGroupId[row['id']] ?? <_Row>[])
              Participant(
                id: row['id'] as int,
                name: row['name'] as String,
                startingBalance: row['starting_balance'] as int,
              ),
          ]),
          expenses: List.unmodifiable(
            (expenseRowsByGroupId[row['id']] ?? <_Row>[]).map(expenseFrom),
          ),
          repayments: List.unmodifiable(
            (repaymentRowsByGroupId[row['id']] ?? <_Row>[]).map(repaymentFrom),
          ),
        ),
    ];
  });

  static int _groupId(_Row row) => row['group_id'] as int;

  static (int groupId, int expenseId) _expenseKey(_Row row) =>
      (row['group_id'] as int, row['expense_id'] as int);

  @override
  Future<void> saveGroup(Group group) => saveGroups([group]);

  @override
  Future<void> saveGroups(List<Group> groups) =>
      _database.writeTransaction((transaction) async {
        for (final group in groups) {
          await _save(group, transaction);
        }
      });

  static Future<void> _save(Group group, SqliteWriteContext transaction) async {
    await transaction.execute('DELETE FROM groups WHERE id = ?', [group.id]);
    await transaction.execute(
      'INSERT INTO groups (id, name, currency_code, decimal_places, you_id, '
      'archived_on, archive_note) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [
        group.id,
        group.name,
        group.currency.code,
        group.currency.decimalPlaces,
        group.youId,
        group.archivedOn?.isoText,
        group.archiveNote,
      ],
    );
    await transaction.executeBatch(
      'INSERT INTO participants (group_id, id, name, starting_balance) '
      'VALUES (?, ?, ?, ?)',
      [
        for (final participant in group.participants)
          [
            group.id,
            participant.id,
            participant.name,
            participant.startingBalance,
          ],
      ],
    );
    await transaction.executeBatch(
      'INSERT INTO expenses (group_id, id, title, date, position, note, '
      'first_for_leftover_id, next_for_leftover_id) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [
        for (final expense in group.expenses)
          [
            group.id,
            expense.id,
            expense.title,
            expense.date.isoText,
            expense.position,
            expense.note,
            expense.firstForLeftoverId,
            expense.nextForLeftoverId,
          ],
      ],
    );
    await transaction.executeBatch(
      'INSERT INTO contributions (group_id, expense_id, payer_id, amount) '
      'VALUES (?, ?, ?, ?)',
      [
        for (final expense in group.expenses)
          for (final contribution in expense.contributions)
            [group.id, expense.id, contribution.payerId, contribution.amount],
      ],
    );
    await transaction.executeBatch(
      'INSERT INTO shares (group_id, expense_id, participant_id, amount) '
      'VALUES (?, ?, ?, ?)',
      [
        for (final expense in group.expenses)
          for (final MapEntry(key: participantId, value: amount)
              in expense.shareByParticipantId.entries)
            [group.id, expense.id, participantId, amount],
      ],
    );
    await transaction.executeBatch(
      'INSERT INTO repayments '
      '(group_id, id, from_id, to_id, amount, date, position, note) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [
        for (final repayment in group.repayments)
          [
            group.id,
            repayment.id,
            repayment.fromId,
            repayment.toId,
            repayment.amount,
            repayment.date.isoText,
            repayment.position,
            repayment.note,
          ],
      ],
    );
  }

  @override
  Future<void> deleteGroup(int groupId) =>
      _database.execute('DELETE FROM groups WHERE id = ?', [groupId]);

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
