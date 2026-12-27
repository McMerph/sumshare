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
  rateNotPositive,
  amountTooLarge,
  repaidThemselves,
  unknownRecord,
}

class ChangeRefusedException implements Exception {
  const ChangeRefusedException(this.reason, {this.participantId});

  final RefusalReason reason;
  final int? participantId;

  @override
  String toString() => 'ChangeRefusedException: ${reason.name}';
}
