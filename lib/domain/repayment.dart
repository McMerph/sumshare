class Repayment {
  const Repayment({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.amount,
  });

  final int id;
  final int fromId;
  final int toId;

  /// In minor units, such as cents.
  final int amount;

  bool involves(int participantId) =>
      fromId == participantId || toId == participantId;
}

typedef SuggestedRepayment = ({int fromId, int toId, int amount});
