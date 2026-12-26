import 'calendar_date.dart';

class Contribution {
  const Contribution({required this.payerId, required this.amount});

  final int payerId;

  /// In minor units, such as cents.
  final int amount;
}

class Expense {
  Expense({
    required this.id,
    required this.title,
    required this.date,
    required this.position,
    required this.note,
    required List<Contribution> contributions,
    required Map<int, int> shareByParticipantId,
    required this.firstForLeftoverId,
    required this.nextForLeftoverId,
  }) : contributions = List.unmodifiable(contributions),
       shareByParticipantId = Map.unmodifiable(shareByParticipantId);

  final int id;
  final String title;
  final CalendarDate date;

  /// The record with the highest position comes first in its day.
  final int position;

  final String note;
  final List<Contribution> contributions;
  final Map<int, int> shareByParticipantId;
  final int firstForLeftoverId;
  final int nextForLeftoverId;

  int get total => totalOf(contributions);

  Expense copyWith({
    int? position,
    int? firstForLeftoverId,
    int? nextForLeftoverId,
  }) => Expense(
    id: id,
    title: title,
    date: date,
    position: position ?? this.position,
    note: note,
    contributions: contributions,
    shareByParticipantId: shareByParticipantId,
    firstForLeftoverId: firstForLeftoverId ?? this.firstForLeftoverId,
    nextForLeftoverId: nextForLeftoverId ?? this.nextForLeftoverId,
  );

  bool involves(int participantId) =>
      shareByParticipantId.containsKey(participantId) ||
      contributions.any(
        (contribution) => contribution.payerId == participantId,
      );
}

int totalOf(Iterable<Contribution> contributions) =>
    contributions.fold(0, (sum, contribution) => sum + contribution.amount);
