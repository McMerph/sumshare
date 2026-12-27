enum RefusalReason {
  nameEmpty,
  nameTaken,
  titleEmpty,
  nobodyPaid,
  nobodyShares,
  payerRepeated,
  amountNotPositive,
  unknownParticipant,
  participantInUse,
  startingBalancesNotZero,
  rateNotPositive,
  amountTooLarge,
  repaidThemselves,
  unknownRecord,
  groupArchived,
  groupNotArchived,
}

class ChangeRefusedException implements Exception {
  const ChangeRefusedException(this.reason, {this.participantId});

  final RefusalReason reason;
  final int? participantId;

  @override
  String toString() => 'ChangeRefusedException: ${reason.name}';
}
