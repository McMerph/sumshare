import 'package:collection/collection.dart';

import 'conversion_rate.dart';
import 'convert_amount.dart';
import 'group_currency.dart';
import 'suggested_repayments.dart';

int balanceOfTheRest(Iterable<int> balances) => -balances.sum;

Map<int, int> balancesFromDebts(
  Iterable<int> participantIds,
  Iterable<SuggestedRepayment> debts,
) {
  final balanceByParticipantId = {for (final id in participantIds) id: 0};
  for (final (:fromId, :toId, :amount) in debts) {
    balanceByParticipantId[fromId] = balanceByParticipantId[fromId]! - amount;
    balanceByParticipantId[toId] = balanceByParticipantId[toId]! + amount;
  }
  return balanceByParticipantId;
}

Map<int, int> convertStartingBalances(
  Map<int, int> startingBalanceByParticipantId, {
  required GroupCurrency from,
  required GroupCurrency to,
  required ConversionRate rate,
}) {
  int convert(int balance) =>
      balance.sign *
      convertAmount(
        balance.abs(),
        minorUnitRate: rate.betweenMinorUnits(from: from, to: to),
        largestAmount: largestAmountIn(to),
      );
  final converted = {
    for (final MapEntry(key: id, value: balance)
        in startingBalanceByParticipantId.entries)
      id: balance == 0 ? 0 : convert(balance),
  };
  final excess = converted.values.sum;
  if (excess == 0) return converted;
  var largestId = converted.keys.first;
  for (final MapEntry(key: id, value: balance) in converted.entries) {
    if (balance * -excess.sign > converted[largestId]! * -excess.sign) {
      largestId = id;
    }
  }
  return {...converted, largestId: converted[largestId]! - excess};
}
