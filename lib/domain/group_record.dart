import 'calendar_date.dart';

sealed class GroupRecord {
  const GroupRecord({
    required this.id,
    required this.date,
    required this.position,
    required this.note,
  });

  final int id;
  final CalendarDate date;
  final int position;
  final String note;

  int get recordedAmount;

  bool involves(int participantId);
}

class Contribution {
  const Contribution({required this.payerId, required this.amount});

  final int payerId;
  final int amount;
}

class Expense extends GroupRecord {
  Expense({
    required super.id,
    required this.title,
    required super.date,
    required super.position,
    required super.note,
    required List<Contribution> contributions,
    required Map<int, int> shareByParticipantId,
    required this.firstForLeftoverId,
    required this.nextForLeftoverId,
  }) : contributions = List.unmodifiable(contributions),
       shareByParticipantId = Map.unmodifiable(shareByParticipantId);

  final String title;
  final List<Contribution> contributions;
  final Map<int, int> shareByParticipantId;
  final int firstForLeftoverId;
  final int nextForLeftoverId;

  int get total => totalOf(contributions);

  @override
  int get recordedAmount => total;

  Expense copyWith({
    int? position,
    List<Contribution>? contributions,
    Map<int, int>? shareByParticipantId,
    int? firstForLeftoverId,
    int? nextForLeftoverId,
  }) => Expense(
    id: id,
    title: title,
    date: date,
    position: position ?? this.position,
    note: note,
    contributions: contributions ?? this.contributions,
    shareByParticipantId: shareByParticipantId ?? this.shareByParticipantId,
    firstForLeftoverId: firstForLeftoverId ?? this.firstForLeftoverId,
    nextForLeftoverId: nextForLeftoverId ?? this.nextForLeftoverId,
  );

  @override
  bool involves(int participantId) =>
      shareByParticipantId.containsKey(participantId) ||
      contributions.any(
        (contribution) => contribution.payerId == participantId,
      );
}

class Repayment extends GroupRecord {
  const Repayment({
    required super.id,
    required this.fromId,
    required this.toId,
    required this.amount,
    required super.date,
    required super.position,
    required super.note,
  });

  final int fromId;
  final int toId;
  final int amount;

  @override
  int get recordedAmount => amount;

  Repayment copyWith({int? position, int? amount}) => Repayment(
    id: id,
    fromId: fromId,
    toId: toId,
    amount: amount ?? this.amount,
    date: date,
    position: position ?? this.position,
    note: note,
  );

  @override
  bool involves(int participantId) =>
      fromId == participantId || toId == participantId;
}

int totalOf(Iterable<Contribution> contributions) =>
    contributions.fold(0, (sum, contribution) => sum + contribution.amount);
