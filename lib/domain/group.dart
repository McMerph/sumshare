import 'dart:math';

import 'package:collection/collection.dart';

import 'calendar_date.dart';
import 'conversion_rate.dart';
import 'convert_amount.dart';
import 'equal_split.dart';
import 'group_currency.dart';
import 'group_record.dart';
import 'participant.dart';
import 'refusal.dart';
import 'share_balance.dart';
import 'starting_balances.dart';
import 'suggested_repayments.dart';

typedef Summary = ({int paid, int share, int balance});

enum OverpaymentReason { senderOwesLess, recipientIsOwedLess }

typedef Overpayment = ({OverpaymentReason reason, int limit, int extra});

class Group {
  const Group({
    required this.id,
    required this.name,
    this.currency = noCurrency,
    this.youId,
    this.participants = const [],
    this.expenses = const [],
    this.repayments = const [],
    this.archivedOn,
    this.archiveNote = '',
  });

  factory Group.create({
    required int id,
    required String name,
    GroupCurrency currency = noCurrency,
  }) => Group(id: id, name: _requireName(name), currency: currency);

  final int id;
  final String name;

  final GroupCurrency currency;
  final int? youId;
  final List<Participant> participants;
  final List<Expense> expenses;
  final List<Repayment> repayments;

  final CalendarDate? archivedOn;

  final String archiveNote;

  bool get isArchived => archivedOn != null;

  Participant? get you =>
      participants.where((participant) => participant.id == youId).firstOrNull;

  Participant participantWithId(int id) {
    _requireParticipants([id]);
    return participants.firstWhere((participant) => participant.id == id);
  }

  List<int> get _participantIds => [
    for (final participant in participants) participant.id,
  ];

  int get _nextForLeftoverId => expenses.isEmpty
      ? participants.first.id
      : expenses.last.nextForLeftoverId;

  List<GroupRecord> get _records => [...expenses, ...repayments];

  bool get hasRecords => _records.isNotEmpty;

  bool isInRecords(int participantId) =>
      _records.any((record) => record.involves(participantId));

  Expense expenseWithId(int id) => _withId(id, expenses);

  Repayment repaymentWithId(int id) => _withId(id, repayments);

  List<GroupRecord> get recordsNewestFirst => _records
    ..sort((first, second) {
      final byDate = second.date.compareTo(first.date);
      return byDate == 0 ? second.position - first.position : byDate;
    });

  Map<int, int> get balanceByParticipantId => {
    for (final participant in participants)
      participant.id: summaryOf(participant.id).balance,
  };

  Summary summaryOf(int participantId) {
    final startingBalance = participantWithId(participantId).startingBalance;
    var paid = 0;
    var share = 0;
    for (final expense in expenses) {
      for (final contribution in expense.contributions) {
        if (contribution.payerId == participantId) paid += contribution.amount;
      }
      share += expense.shareByParticipantId[participantId] ?? 0;
    }
    var balance = startingBalance + paid - share;
    for (final repayment in repayments) {
      if (repayment.fromId == participantId) balance += repayment.amount;
      if (repayment.toId == participantId) balance -= repayment.amount;
    }
    return (paid: paid, share: share, balance: balance);
  }

  List<SuggestedRepayment> get suggestedRepayments =>
      suggestRepayments(balanceByParticipantId);

  Overpayment? overpaymentOf({
    required int fromId,
    required int toId,
    required int amount,
    int? editedRepaymentId,
  }) {
    final before = editedRepaymentId == null
        ? this
        : deleteRepayment(editedRepaymentId);
    final senderOwes = max(0, -before.summaryOf(fromId).balance);
    final recipientIsOwed = max(0, before.summaryOf(toId).balance);
    if (amount > senderOwes) {
      return (
        reason: OverpaymentReason.senderOwesLess,
        limit: senderOwes,
        extra: amount - senderOwes,
      );
    }
    if (amount > recipientIsOwed) {
      return (
        reason: OverpaymentReason.recipientIsOwedLess,
        limit: recipientIsOwed,
        extra: amount - recipientIsOwed,
      );
    }
    return null;
  }

  Group rename(String name) => _copy(name: _requireName(name));

  bool keepsNumbersIn(GroupCurrency currency, ConversionRate rate) =>
      rate.isOne && currency.decimalPlaces == this.currency.decimalPlaces;

  bool convertsExactly(GroupCurrency currency, ConversionRate rate) {
    final minorUnitRate = rate.betweenMinorUnits(
      from: this.currency,
      to: currency,
    );
    final after = changeCurrency(currency, rate: rate)._amounts;
    return _amounts.indexed.every((item) {
      final (index, amount) = item;
      return minorUnitRate.isExact(before: amount, after: after[index]);
    });
  }

  List<int> get _amounts => [
    for (final expense in expenses) ...[
      for (final contribution in expense.contributions) contribution.amount,
      ...expense.shareByParticipantId.values,
    ],
    for (final repayment in repayments) repayment.amount,
    for (final participant in participants) participant.startingBalance.abs(),
  ];

  Group changeCurrency(GroupCurrency currency, {ConversionRate? rate}) {
    final usedRate = rate ?? ConversionRate.one;
    if (!usedRate.isPositive) {
      throw const ChangeRefusedException(RefusalReason.rateNotPositive);
    }
    final minorUnitRate = usedRate.betweenMinorUnits(
      from: this.currency,
      to: currency,
    );
    int convert(int amount) => convertAmount(
      amount,
      minorUnitRate: minorUnitRate,
      largestAmount: largestAmountIn(currency),
    );
    final converted = _copy(
      currency: currency,
      expenses: [
        for (final expense in expenses)
          expense.copyWith(
            contributions: [
              for (final Contribution(:payerId, :amount)
                  in expense.contributions)
                Contribution(payerId: payerId, amount: convert(amount)),
            ],
          ),
      ],
      repayments: [
        for (final repayment in repayments)
          repayment.copyWith(amount: convert(repayment.amount)),
      ],
      participants: _participantsStartingAt(
        convertStartingBalances(
          {
            for (final Participant(:id, :startingBalance) in participants)
              id: startingBalance,
          },
          from: this.currency,
          to: currency,
          rate: usedRate,
        ),
      ),
    );
    return minorUnitRate.isOne
        ? converted
        : converted._splitEveryExpenseAgain();
  }

  Group _splitEveryExpenseAgain() {
    final splitExpenses = <Expense>[];
    for (final expense in expenses) {
      final firstForLeftoverId =
          splitExpenses.lastOrNull?.nextForLeftoverId ??
          expense.firstForLeftoverId;
      final split = splitEqually(
        total: expense.total,
        sharedByIds: expense.shareByParticipantId.keys.toSet(),
        participantIds: _participantIds,
        firstForLeftoverId: firstForLeftoverId,
      );
      splitExpenses.add(
        expense.copyWith(
          shareByParticipantId: split.shareByParticipantId,
          firstForLeftoverId: firstForLeftoverId,
          nextForLeftoverId: split.nextForLeftoverId,
        ),
      );
    }
    return _copy(expenses: splitExpenses);
  }

  Group addParticipant(String name) => _copy(
    participants: [
      ...participants,
      Participant(
        id: _nextId(_participantIds),
        name: _requireFreeName(
          name,
          takenNames: participants.map((participant) => participant.name),
        ),
      ),
    ],
  );

  Group setStartingBalances(Map<int, int> startingBalanceByParticipantId) {
    _requireParticipants(startingBalanceByParticipantId.keys);
    for (final MapEntry(key: id, value: balance)
        in startingBalanceByParticipantId.entries) {
      if (balance.abs() > largestAmountIn(currency)) {
        throw ChangeRefusedException(
          RefusalReason.amountTooLarge,
          participantId: id,
        );
      }
    }
    if (startingBalanceByParticipantId.values.sum != 0) {
      throw const ChangeRefusedException(RefusalReason.startingBalancesNotZero);
    }
    return _copy(
      participants: _participantsStartingAt(startingBalanceByParticipantId),
    );
  }

  List<Participant> _participantsStartingAt(
    Map<int, int> startingBalanceByParticipantId,
  ) => [
    for (final participant in participants)
      participant.copyWith(
        startingBalance: startingBalanceByParticipantId[participant.id] ?? 0,
      ),
  ];

  Group chooseYou(int? participantId) {
    if (participantId != null) _requireParticipants([participantId]);
    return _copy(you: (id: participantId));
  }

  Group renameParticipants(Map<int, String> nameById) {
    _requireParticipants(nameById.keys);
    final newNameById = {
      for (final participant in participants)
        if (!nameById.containsKey(participant.id))
          participant.id: participant.name,
    };
    for (final MapEntry(key: id, value: name) in nameById.entries) {
      newNameById[id] = _requireFreeName(
        name,
        takenNames: newNameById.values,
        participantId: id,
      );
    }
    return _copy(
      participants: [
        for (final participant in participants)
          participant.copyWith(name: newNameById[participant.id]),
      ],
    );
  }

  Group keepParticipants(Map<int, String> nameById) {
    _requireParticipants(nameById.keys);
    var group = this;
    for (final participant in participants) {
      if (!nameById.containsKey(participant.id)) {
        group = group.deleteParticipant(participant.id);
      }
    }
    return group.renameParticipants({
      for (final Participant(:id, :name) in group.participants)
        if (nameById[id] case final newName? when newName != name) id: newName,
    });
  }

  Group deleteParticipant(int id) {
    _requireParticipants([id]);
    if (isInRecords(id) || participantWithId(id).startingBalance != 0) {
      throw const ChangeRefusedException(RefusalReason.participantInUse);
    }
    final successorId = idAfter(id, _participantIds);
    int passOn(int turnId) => turnId == id ? successorId : turnId;
    return _copy(
      you: (id: youId == id ? null : youId),
      participants: participants
          .where((participant) => participant.id != id)
          .toList(),
      expenses: [
        for (final expense in expenses)
          expense.copyWith(
            firstForLeftoverId: passOn(expense.firstForLeftoverId),
            nextForLeftoverId: passOn(expense.nextForLeftoverId),
          ),
      ],
    );
  }

  SharedBalance shareOfBalance(int participantId) => shareBalance(
    balanceByParticipantId,
    leavingId: participantId,
    firstForLeftoverId: _nextForLeftoverId,
  );

  Group continueWithout(int participantId, {required int newGroupId}) {
    final startingBalances = shareOfBalance(participantId)
        .newBalanceByParticipantId;
    return Group(
      id: newGroupId,
      name: name,
      currency: currency,
      youId: youId == participantId ? null : youId,
      participants: [
        for (final participant in participants)
          if (startingBalances[participant.id] case final startingBalance?)
            participant.copyWith(startingBalance: startingBalance),
      ],
    );
  }

  EqualSplit splitOfExpense({
    int? editedExpenseId,
    required int total,
    required Set<int> sharedByIds,
  }) {
    _requireSharedBy(sharedByIds);
    if (editedExpenseId == null) {
      return splitEqually(
        total: total,
        sharedByIds: sharedByIds,
        participantIds: _participantIds,
        firstForLeftoverId: _nextForLeftoverId,
      );
    }
    final split = _splitAgain(
      expenseWithId(editedExpenseId),
      total: total,
      sharedByIds: sharedByIds,
    );
    final isLatest = editedExpenseId == expenses.last.id;
    return (
      shareByParticipantId: split.shareByParticipantId,
      takesLeftoverIds: split.takesLeftoverIds,
      nextForLeftoverId: isLatest
          ? split.nextForLeftoverId
          : _nextForLeftoverId,
    );
  }

  EqualSplit _splitAgain(
    Expense old, {
    required int total,
    required Set<int> sharedByIds,
  }) {
    final split = splitEqually(
      total: total,
      sharedByIds: sharedByIds,
      participantIds: _participantIds,
      firstForLeftoverId: old.firstForLeftoverId,
    );
    final isSameSplit =
        total == old.total &&
        sharedByIds.length == old.shareByParticipantId.length &&
        sharedByIds.every(old.shareByParticipantId.containsKey);
    if (!isSameSplit) return split;
    return (
      shareByParticipantId: old.shareByParticipantId,
      takesLeftoverIds: split.takesLeftoverIds,
      nextForLeftoverId: old.nextForLeftoverId,
    );
  }

  Group addExpense({
    required String title,
    required CalendarDate date,
    String note = '',
    required List<Contribution> contributions,
    required Set<int> sharedByIds,
  }) {
    _checkExpense(title, contributions, sharedByIds);
    final split = splitOfExpense(
      total: totalOf(contributions),
      sharedByIds: sharedByIds,
    );
    return _copy(
      expenses: [
        ...expenses,
        Expense(
          id: _nextRecordId,
          title: title.trim(),
          date: date,
          position: _topPositionOn(date),
          note: note.trim(),
          contributions: contributions,
          shareByParticipantId: split.shareByParticipantId,
          firstForLeftoverId: _nextForLeftoverId,
          nextForLeftoverId: split.nextForLeftoverId,
        ),
      ],
    );
  }

  Group editExpense(
    int id, {
    required String title,
    required CalendarDate date,
    required String note,
    required List<Contribution> contributions,
    required Set<int> sharedByIds,
  }) {
    final old = expenseWithId(id);
    _checkExpense(title, contributions, sharedByIds);
    final split = _splitAgain(
      old,
      total: totalOf(contributions),
      sharedByIds: sharedByIds,
    );
    final edited = Expense(
      id: id,
      title: title.trim(),
      date: date,
      position: date == old.date ? old.position : _topPositionOn(date),
      note: note.trim(),
      contributions: contributions,
      shareByParticipantId: split.shareByParticipantId,
      firstForLeftoverId: old.firstForLeftoverId,
      nextForLeftoverId: split.nextForLeftoverId,
    );
    return _copy(
      expenses: [
        for (final expense in expenses) expense.id == id ? edited : expense,
      ],
    );
  }

  Group moveRecord(int id, {required int toIndex}) {
    final date = _withId(id, _records).date;
    final day = recordsNewestFirst
        .where((record) => record.date == date)
        .toList();
    final idsInOrder = [
      for (final record in day)
        if (record.id != id) record.id,
    ]..insert(toIndex, id);
    final positionById = {
      for (final (index, recordId) in idsInOrder.indexed)
        recordId: day[index].position,
    };
    return _copy(
      expenses: [
        for (final expense in expenses)
          expense.copyWith(position: positionById[expense.id]),
      ],
      repayments: [
        for (final repayment in repayments)
          repayment.copyWith(position: positionById[repayment.id]),
      ],
    );
  }

  Group deleteExpense(int id) {
    final deleted = expenseWithId(id);
    return _copy(
      expenses: expenses.where((expense) => expense != deleted).toList(),
    );
  }

  Group addRepayment({
    required int fromId,
    required int toId,
    required int amount,
    required CalendarDate date,
    String note = '',
  }) => _copy(
    repayments: [
      ...repayments,
      _checkedRepayment(
        id: _nextRecordId,
        fromId: fromId,
        toId: toId,
        amount: amount,
        date: date,
        position: _topPositionOn(date),
        note: note,
      ),
    ],
  );

  Group editRepayment(
    int id, {
    required int fromId,
    required int toId,
    required int amount,
    required CalendarDate date,
    required String note,
  }) {
    final old = repaymentWithId(id);
    final edited = _checkedRepayment(
      id: id,
      fromId: fromId,
      toId: toId,
      amount: amount,
      date: date,
      position: date == old.date ? old.position : _topPositionOn(date),
      note: note,
    );
    return _copy(
      repayments: [
        for (final repayment in repayments)
          repayment.id == id ? edited : repayment,
      ],
    );
  }

  Group deleteRepayment(int id) {
    final deleted = repaymentWithId(id);
    return _copy(
      repayments: repayments
          .where((repayment) => repayment != deleted)
          .toList(),
    );
  }

  Repayment _checkedRepayment({
    required int id,
    required int fromId,
    required int toId,
    required int amount,
    required CalendarDate date,
    required int position,
    required String note,
  }) {
    if (fromId == toId) {
      throw const ChangeRefusedException(RefusalReason.repaidThemselves);
    }
    if (amount <= 0) {
      throw const ChangeRefusedException(RefusalReason.amountNotPositive);
    }
    _requireParticipants([fromId, toId]);
    return Repayment(
      id: id,
      fromId: fromId,
      toId: toId,
      amount: amount,
      date: date,
      position: position,
      note: note.trim(),
    );
  }

  void _checkExpense(
    String title,
    List<Contribution> contributions,
    Set<int> sharedByIds,
  ) {
    if (title.trim().isEmpty) {
      throw const ChangeRefusedException(RefusalReason.titleEmpty);
    }
    if (contributions.isEmpty) {
      throw const ChangeRefusedException(RefusalReason.nobodyPaid);
    }
    _requireSharedBy(sharedByIds);
    final payerIds = contributions.map((contribution) => contribution.payerId);
    if (payerIds.toSet().length != contributions.length) {
      throw const ChangeRefusedException(RefusalReason.payerRepeated);
    }
    if (contributions.any((contribution) => contribution.amount <= 0)) {
      throw const ChangeRefusedException(RefusalReason.amountNotPositive);
    }
    _requireParticipants(payerIds);
  }

  void _requireSharedBy(Set<int> ids) {
    if (ids.isEmpty) {
      throw const ChangeRefusedException(RefusalReason.nobodyShares);
    }
    _requireParticipants(ids);
  }

  static String _requireFreeName(
    String name, {
    required Iterable<String> takenNames,
    int? participantId,
  }) {
    final trimmed = _requireName(name, participantId: participantId);
    final isTaken = takenNames.any(
      (taken) => taken.toLowerCase() == trimmed.toLowerCase(),
    );
    if (isTaken) {
      throw ChangeRefusedException(
        RefusalReason.nameTaken,
        participantId: participantId,
      );
    }
    return trimmed;
  }

  static String _requireName(String name, {int? participantId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ChangeRefusedException(
        RefusalReason.nameEmpty,
        participantId: participantId,
      );
    }
    return trimmed;
  }

  void _requireParticipants(Iterable<int> ids) {
    if (!ids.every(_participantIds.contains)) {
      throw const ChangeRefusedException(RefusalReason.unknownParticipant);
    }
  }

  static T _withId<T extends GroupRecord>(int id, List<T> records) =>
      records.firstWhere(
        (record) => record.id == id,
        orElse: () =>
            throw const ChangeRefusedException(RefusalReason.unknownRecord),
      );

  int _topPositionOn(CalendarDate date) =>
      _records
          .where((record) => record.date == date)
          .map((record) => record.position)
          .fold(0, max) +
      1;

  int get _nextRecordId => _nextId(_records.map((record) => record.id));

  static int _nextId(Iterable<int> ids) => ids.fold(0, max) + 1;

  Group archive({required CalendarDate on, String note = ''}) {
    _requireNotArchived();
    return _withArchive(on: on, note: note);
  }

  Group unarchive() => _withArchive(on: null);

  Group changeArchiveNote(String note) {
    if (!isArchived) {
      throw const ChangeRefusedException(RefusalReason.groupNotArchived);
    }
    return _withArchive(on: archivedOn, note: note);
  }

  Group _withArchive({required CalendarDate? on, String note = ''}) => Group(
    id: id,
    name: name,
    currency: currency,
    youId: youId,
    participants: participants,
    expenses: expenses,
    repayments: repayments,
    archivedOn: on,
    archiveNote: note.trim(),
  );

  void _requireNotArchived() {
    if (isArchived) {
      throw const ChangeRefusedException(RefusalReason.groupArchived);
    }
  }

  Group _copy({
    String? name,
    GroupCurrency? currency,
    ({int? id})? you,
    List<Participant>? participants,
    List<Expense>? expenses,
    List<Repayment>? repayments,
  }) {
    _requireNotArchived();
    return Group(
      id: id,
      name: name ?? this.name,
      currency: currency ?? this.currency,
      youId: you == null ? youId : you.id,
      participants: List.unmodifiable(participants ?? this.participants),
      expenses: List.unmodifiable(expenses ?? this.expenses),
      repayments: List.unmodifiable(repayments ?? this.repayments),
    );
  }
}
