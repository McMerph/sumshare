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
  repaidThemselves,
  unknownRecord,
}

class ChangeRefusedException implements Exception {
  const ChangeRefusedException(this.reason);

  final RefusalReason reason;

  @override
  String toString() => 'ChangeRefusedException: ${reason.name}';
}
