import 'dart:math';

import 'calendar_date.dart';
import 'equal_split.dart';
import 'expense.dart';
import 'group_currency.dart';
import 'participant.dart';
import 'refusal.dart';
import 'repayment.dart';
import 'suggested_repayments.dart';

typedef Summary = ({int paid, int share, int balance});

class Group {
  const Group({
    required this.id,
    required this.name,
    this.currency = noCurrency,
    this.youId,
    this.participants = const [],
    this.expenses = const [],
    this.repayments = const [],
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

  Participant? get you =>
      participants.where((participant) => participant.id == youId).firstOrNull;

  List<int> get _participantIds => [
    for (final participant in participants) participant.id,
  ];

  int get _nextForLeftoverId => expenses.isEmpty
      ? participants.first.id
      : expenses.last.nextForLeftoverId;

  Expense expenseWithId(int id) {
    _requireRecord(id, expenses.map((expense) => expense.id));
    return expenses.firstWhere((expense) => expense.id == id);
  }

  List<Expense> get expensesNewestFirst => [...expenses]
    ..sort((first, second) {
      final byDate = second.date.compareTo(first.date);
      return byDate == 0 ? second.position - first.position : byDate;
    });

  Map<int, int> get balanceByParticipantId => {
    for (final participant in participants)
      participant.id: summaryOf(participant.id).balance,
  };

  Summary summaryOf(int participantId) {
    _requireParticipants([participantId]);
    var paid = 0;
    var share = 0;
    for (final expense in expenses) {
      for (final contribution in expense.contributions) {
        if (contribution.payerId == participantId) paid += contribution.amount;
      }
      share += expense.shareByParticipantId[participantId] ?? 0;
    }
    var balance = paid - share;
    for (final repayment in repayments) {
      if (repayment.fromId == participantId) balance += repayment.amount;
      if (repayment.toId == participantId) balance -= repayment.amount;
    }
    return (paid: paid, share: share, balance: balance);
  }

  List<SuggestedRepayment> get suggestedRepayments =>
      suggestRepayments(balanceByParticipantId);

  bool isOverpayment({
    required int fromId,
    required int toId,
    required int amount,
    int? editedRepaymentId,
  }) {
    final before = editedRepaymentId == null
        ? this
        : deleteRepayment(editedRepaymentId);
    return amount > max(0, -before.summaryOf(fromId).balance) ||
        amount > max(0, before.summaryOf(toId).balance);
  }

  Group addParticipant(String name) => _copy(
    participants: [
      ...participants,
      Participant(id: _nextId(_participantIds), name: _availableName(name)),
    ],
  );

  Group chooseYou(int participantId) {
    _requireParticipants([participantId]);
    return _copy(youId: participantId);
  }

  Group renameParticipant(int id, String name) {
    _requireParticipants([id]);
    final newName = _availableName(name, renamedId: id);
    return _copy(
      participants: [
        for (final participant in participants)
          participant.id == id
              ? Participant(id: id, name: newName)
              : participant,
      ],
    );
  }

  Group deleteParticipant(int id) {
    _requireParticipants([id]);
    final inUse =
        expenses.any((expense) => expense.involves(id)) ||
        repayments.any((repayment) => repayment.involves(id));
    if (inUse) {
      throw const ChangeRefusedException(RefusalReason.participantInUse);
    }
    final successorId = idAfter(id, _participantIds);
    int passOn(int turnId) => turnId == id ? successorId : turnId;
    return _copy(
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
          id: _nextId(expenses.map((expense) => expense.id)),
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

  Group moveExpense(int id, {required int toIndex}) {
    final date = expenseWithId(id).date;
    final day = expensesNewestFirst
        .where((expense) => expense.date == date)
        .toList();
    final idsInOrder = [
      for (final expense in day)
        if (expense.id != id) expense.id,
    ]..insert(toIndex, id);
    final positionById = {
      for (final (index, expenseId) in idsInOrder.indexed)
        expenseId: day[index].position,
    };
    return _copy(
      expenses: [
        for (final expense in expenses)
          expense.copyWith(position: positionById[expense.id]),
      ],
    );
  }

  Group deleteExpense(int id) {
    _requireRecord(id, expenses.map((expense) => expense.id));
    return _copy(
      expenses: expenses.where((expense) => expense.id != id).toList(),
    );
  }

  Group addRepayment({
    required int fromId,
    required int toId,
    required int amount,
  }) => _copy(
    repayments: [
      ...repayments,
      _checkedRepayment(
        id: _nextId(repayments.map((repayment) => repayment.id)),
        fromId: fromId,
        toId: toId,
        amount: amount,
      ),
    ],
  );

  Group editRepayment(
    int id, {
    required int fromId,
    required int toId,
    required int amount,
  }) {
    _requireRecord(id, repayments.map((repayment) => repayment.id));
    final edited = _checkedRepayment(
      id: id,
      fromId: fromId,
      toId: toId,
      amount: amount,
    );
    return _copy(
      repayments: [
        for (final repayment in repayments)
          repayment.id == id ? edited : repayment,
      ],
    );
  }

  Group deleteRepayment(int id) {
    _requireRecord(id, repayments.map((repayment) => repayment.id));
    return _copy(
      repayments: repayments.where((repayment) => repayment.id != id).toList(),
    );
  }

  Repayment _checkedRepayment({
    required int id,
    required int fromId,
    required int toId,
    required int amount,
  }) {
    if (fromId == toId) {
      throw const ChangeRefusedException(RefusalReason.repaidThemselves);
    }
    if (amount <= 0) {
      throw const ChangeRefusedException(RefusalReason.amountNotPositive);
    }
    _requireParticipants([fromId, toId]);
    return Repayment(id: id, fromId: fromId, toId: toId, amount: amount);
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

  String _availableName(String name, {int? renamedId}) {
    final trimmed = _requireName(name);
    final taken = participants.any(
      (participant) =>
          participant.id != renamedId &&
          participant.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (taken) throw const ChangeRefusedException(RefusalReason.nameTaken);
    return trimmed;
  }

  static String _requireName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ChangeRefusedException(RefusalReason.nameEmpty);
    }
    return trimmed;
  }

  void _requireParticipants(Iterable<int> ids) {
    if (!ids.every(_participantIds.contains)) {
      throw const ChangeRefusedException(RefusalReason.unknownParticipant);
    }
  }

  void _requireRecord(int id, Iterable<int> ids) {
    if (!ids.contains(id)) {
      throw const ChangeRefusedException(RefusalReason.unknownRecord);
    }
  }

  int _topPositionOn(CalendarDate date) =>
      expenses
          .where((expense) => expense.date == date)
          .map((expense) => expense.position)
          .fold(0, max) +
      1;

  static int _nextId(Iterable<int> ids) => ids.fold(0, max) + 1;

  Group _copy({
    int? youId,
    List<Participant>? participants,
    List<Expense>? expenses,
    List<Repayment>? repayments,
  }) => Group(
    id: id,
    name: name,
    currency: currency,
    youId: youId ?? this.youId,
    participants: List.unmodifiable(participants ?? this.participants),
    expenses: List.unmodifiable(expenses ?? this.expenses),
    repayments: List.unmodifiable(repayments ?? this.repayments),
  );
}
