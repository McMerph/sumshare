import 'equal_split.dart';

typedef SharedBalance = ({
  Map<int, int> shareByParticipantId,
  Map<int, int> newBalanceByParticipantId,
  int nextForLeftoverId,
});

SharedBalance shareBalance(
  Map<int, int> balanceByParticipantId, {
  required int leavingId,
  required int firstForLeftoverId,
}) {
  final balance = balanceByParticipantId[leavingId]!;
  final participantIds = balanceByParticipantId.keys.toList();
  final remainingIds = [
    for (final id in participantIds)
      if (id != leavingId) id,
  ];
  final split = splitEqually(
    total: balance.abs(),
    sharedByIds: remainingIds.toSet(),
    participantIds: remainingIds,
    firstForLeftoverId: firstForLeftoverId == leavingId
        ? idAfter(leavingId, participantIds)
        : firstForLeftoverId,
  );
  final shareByParticipantId = {
    for (final MapEntry(key: id, value: share)
        in split.shareByParticipantId.entries)
      id: balance.isNegative ? -share : share,
  };
  return (
    shareByParticipantId: shareByParticipantId,
    newBalanceByParticipantId: {
      for (final MapEntry(key: id, value: share)
          in shareByParticipantId.entries)
        id: balanceByParticipantId[id]! + share,
    },
    nextForLeftoverId: split.nextForLeftoverId,
  );
}
