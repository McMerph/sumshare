typedef EqualSplit = ({
  Map<int, int> shareByParticipantId,
  Set<int> takesLeftoverIds,
  int nextForLeftoverId,
});

EqualSplit splitEqually({
  required int total,
  required Set<int> sharedByIds,
  required List<int> participantIds,
  required int firstForLeftoverId,
}) {
  final start = participantIds.indexOf(firstForLeftoverId);
  final idsInTurn = [
    ...participantIds.skip(start),
    ...participantIds.take(start),
  ];
  final sharingIds = idsInTurn.where(sharedByIds.contains).toList();
  final share = total ~/ sharingIds.length;
  final leftover = total % sharingIds.length;
  final takesLeftoverIds = sharingIds.take(leftover).toSet();
  return (
    shareByParticipantId: {
      for (final id in participantIds)
        if (sharedByIds.contains(id))
          id: takesLeftoverIds.contains(id) ? share + 1 : share,
    },
    takesLeftoverIds: takesLeftoverIds,
    nextForLeftoverId: leftover == 0
        ? firstForLeftoverId
        : idAfter(takesLeftoverIds.last, participantIds),
  );
}

int idAfter(int id, List<int> ids) => ids[(ids.indexOf(id) + 1) % ids.length];
