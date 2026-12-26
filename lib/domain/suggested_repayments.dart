import 'dart:math';

typedef SuggestedRepayment = ({int fromId, int toId, int amount});

List<SuggestedRepayment> suggestRepayments(
  Map<int, int> balanceByParticipantId,
) {
  final left = {...balanceByParticipantId};
  final suggestions = <SuggestedRepayment>[];
  while (left.values.any((balance) => balance != 0)) {
    var fromId = left.keys.first;
    var toId = left.keys.first;
    for (final id in left.keys) {
      // On a tie, keep the person who joined first.
      if (left[id]! < left[fromId]!) fromId = id;
      if (left[id]! > left[toId]!) toId = id;
    }
    final amount = min(-left[fromId]!, left[toId]!);
    suggestions.add((fromId: fromId, toId: toId, amount: amount));
    left[fromId] = left[fromId]! + amount;
    left[toId] = left[toId]! - amount;
  }
  return suggestions;
}
