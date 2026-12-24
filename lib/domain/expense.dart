class Contribution {
  const Contribution({
    required this.payerId,
    required this.amount,
    this.comment = '',
  });

  final int payerId;

  /// In minor units, such as cents.
  final int amount;

  final String comment;
}

class Expense {
  Expense({
    required this.id,
    required this.title,
    required List<Contribution> contributions,
    required Map<int, int> shareByParticipantId,
    required this.firstForLeftoverId,
    required this.nextForLeftoverId,
  }) : contributions = List.unmodifiable(contributions),
       shareByParticipantId = Map.unmodifiable(shareByParticipantId);

  final int id;
  final String title;
  final List<Contribution> contributions;
  final Map<int, int> shareByParticipantId;
  final int firstForLeftoverId;
  final int nextForLeftoverId;

  int get total => totalOf(contributions);

  bool involves(int participantId) =>
      shareByParticipantId.containsKey(participantId) ||
      contributions.any(
        (contribution) => contribution.payerId == participantId,
      );
}

int totalOf(Iterable<Contribution> contributions) =>
    contributions.fold(0, (sum, contribution) => sum + contribution.amount);
