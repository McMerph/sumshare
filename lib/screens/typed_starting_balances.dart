import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';

import '../domain/group_currency.dart';
import '../domain/starting_balances.dart';
import '../domain/suggested_repayments.dart';
import 'amount_field.dart';
import 'amount_format.dart';
import 'typed_participant.dart';

enum StartingBalancesView { balances, whoOwesWhom }

class TypedBalance {
  TypedBalance(AmountFormat amounts)
    : field = AmountField(amounts, showsAllDecimals: true);

  final AmountField field;
  final autoFocus = FocusNode();
  bool isOwed = false;

  int? get balance => switch (field.amount) {
    null => null,
    final amount => isOwed ? amount : -amount,
  };

  void show(int? balance) {
    isOwed = (balance ?? 0) > 0;
    if (balance == null || balance == 0) {
      field.controller.clear();
    } else {
      field.show(balance.abs());
    }
  }

  void dispose() {
    field.dispose();
    autoFocus.dispose();
  }
}

class TypedDebt {
  TypedDebt({
    required this.from,
    required this.to,
    required AmountFormat amounts,
  }) : field = AmountField(amounts, showsAllDecimals: true);

  TypedParticipant from;
  TypedParticipant to;
  final AmountField field;
}

/// They always add up to zero, because [auto] is calculated from the others, or
/// everyone is calculated from the [debts].
class TypedStartingBalances {
  TypedStartingBalances(this._currency, this._participants);

  GroupCurrency _currency;
  final List<TypedParticipant> _participants;

  late AmountFormat amounts = AmountFormat(_currency);

  var view = StartingBalancesView.balances;
  final _typedByParticipant = <TypedParticipant, TypedBalance>{};
  TypedParticipant? auto;
  TypedParticipant? _chosenAuto;
  final debts = <TypedDebt>[];
  TypedDebt? debtWithoutAmount;

  TypedBalance typedBalanceOf(TypedParticipant participant) =>
      _typedByParticipant.putIfAbsent(participant, () => TypedBalance(amounts));

  Map<TypedParticipant, int>? get balanceByParticipant => switch (view) {
    StartingBalancesView.balances => _fromBalances,
    StartingBalancesView.whoOwesWhom => _fromDebts,
  };

  Map<TypedParticipant, int>? get _fromBalances {
    final typed = <TypedParticipant, int>{};
    for (final participant in _participants) {
      if (participant == auto) continue;
      final balance = typedBalanceOf(participant).balance;
      if (balance == null) return null;
      typed[participant] = balance;
    }
    return {
      for (final participant in _participants)
        participant: typed[participant] ?? balanceOfTheRest(typed.values),
    };
  }

  Map<TypedParticipant, int>? get _fromDebts {
    final typed = <SuggestedRepayment>[];
    for (final debt in debts) {
      final amount = debt.field.amount;
      if (amount == null) return null;
      typed.add((
        fromId: _participants.indexOf(debt.from),
        toId: _participants.indexOf(debt.to),
        amount: amount,
      ));
    }
    final balanceByPosition = balancesFromDebts(
      _participants.indexed.map((item) => item.$1),
      typed,
    );
    return {
      for (final (position, participant) in _participants.indexed)
        participant: balanceByPosition[position]!,
    };
  }

  int? balanceOf(TypedParticipant participant) {
    if (view == StartingBalancesView.balances && participant != auto) {
      return typedBalanceOf(participant).balance;
    }
    return balanceByParticipant?[participant];
  }

  bool isTooLarge(TypedParticipant participant) =>
      (balanceOf(participant) ?? 0).abs() > largestAmountIn(_currency);

  List<Object?> get content => [
    for (final participant in _participants)
      if (balanceOf(participant) case final balance when balance != 0)
        (participant, balance ?? typedBalanceOf(participant).field.text),
    if (balanceByParticipant == null)
      for (final debt in debts) debt.field.text,
  ];

  bool get hasAmounts =>
      content.isNotEmpty ||
      debts.any((debt) => debt.field.text.trim().isNotEmpty);

  void changeCurrency(GroupCurrency currency) {
    assert(!hasAmounts);
    _currency = currency;
    amounts = AmountFormat(currency);
    _disposeLater([
      for (final typed in _typedByParticipant.values) typed.dispose,
      for (final debt in debts) debt.field.dispose,
    ]);
    _typedByParticipant.clear();
    debts.setAll(0, [
      for (final TypedDebt(:from, :to) in debts)
        TypedDebt(from: from, to: to, amounts: amounts),
    ]);
  }

  void show(Map<TypedParticipant, int> balanceByParticipant) {
    for (final MapEntry(key: participant, value: balance)
        in balanceByParticipant.entries) {
      typedBalanceOf(participant).show(balance);
    }
  }

  void showView(StartingBalancesView next) {
    if (next == view) return;
    final balanceByParticipant = this.balanceByParticipant!;
    view = next;
    replaceAll(balanceByParticipant);
  }

  void replaceAll(Map<TypedParticipant, int> balanceByParticipant) {
    _removeDebts(debts.toList());
    switch (view) {
      case StartingBalancesView.balances:
        show(balanceByParticipant);
      case StartingBalancesView.whoOwesWhom:
        _showDebtsOf(balanceByParticipant);
    }
  }

  void _showDebtsOf(Map<TypedParticipant, int> balanceByParticipant) {
    final suggestions = suggestRepayments({
      for (final (position, participant) in _participants.indexed)
        position: balanceByParticipant[participant]!,
    });
    for (final (:fromId, :toId, :amount) in suggestions) {
      debts.add(
        TypedDebt(
          from: _participants[fromId],
          to: _participants[toId],
          amounts: amounts,
        )..field.show(amount),
      );
    }
  }

  void addDebt() => debts.add(
    TypedDebt(
      from: _participants.firstWhere(
        (participant) => participant != auto && participant.name.isNotEmpty,
      ),
      to: auto!,
      amounts: amounts,
    ),
  );

  void removeDebt(TypedDebt debt) => _removeDebts([debt]);

  void _removeDebts(List<TypedDebt> removed) {
    debts.removeWhere(removed.contains);
    _disposeLater([for (final debt in removed) debt.field.dispose]);
  }

  void chooseAuto(TypedParticipant participant) {
    assert(balanceByParticipant != null);
    _chosenAuto = participant;
    _moveAuto(participant);
  }

  void update({required TypedParticipant? you}) {
    debtWithoutAmount = null;
    final next =
        [_chosenAuto, you, ..._participants].nonNulls.firstWhereOrNull(
          (participant) =>
              participant.name.isNotEmpty &&
              _participants.contains(participant),
        ) ??
        _participants.firstOrNull;
    // Moving it now would clear its row, because there is no number to put there.
    final mustStay =
        _participants.contains(auto) && balanceByParticipant == null;
    if (next != auto && !mustStay) _moveAuto(next);
  }

  void _moveAuto(TypedParticipant? next) {
    if (auto case final before? when _participants.contains(before)) {
      typedBalanceOf(before).show(balanceByParticipant?[before]);
    }
    auto = next;
  }

  void remove(TypedParticipant participant) {
    assert(_participants.contains(participant));
    final isPassingMoneyOn =
        balanceByParticipant?[participant] == 0 &&
        debts.any(
          (debt) =>
              debt.field.amount != 0 &&
              (debt.from == participant || debt.to == participant),
        );
    if (isPassingMoneyOn) replaceAll(balanceByParticipant!);
    final removed = _typedByParticipant.remove(participant);
    if (participant == _chosenAuto) _chosenAuto = null;
    if (participant == auto) auto = null;
    _disposeLater([?removed?.dispose]);
    _removeDebts([
      for (final debt in debts)
        if (debt.from == participant || debt.to == participant) debt,
    ]);
  }

  // The fields are still on the screen until the next frame.
  void _disposeLater(List<VoidCallback> disposals) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final dispose in disposals) {
          dispose();
        }
      });

  TypedParticipant? get unreadableInHiddenRow => switch (view) {
    StartingBalancesView.whoOwesWhom => null,
    StartingBalancesView.balances => _participants.firstWhereOrNull(
      (participant) =>
          participant != auto &&
          participant.name.isEmpty &&
          typedBalanceOf(participant).balance == null,
    ),
  };

  bool goToUnreadable() {
    final fields = switch (view) {
      StartingBalancesView.balances => [
        for (final participant in _participants)
          if (participant != auto) typedBalanceOf(participant).field,
      ],
      StartingBalancesView.whoOwesWhom => [
        for (final debt in debts) debt.field,
      ],
    };
    final unreadable = fields.firstWhereOrNull((field) => field.amount == null);
    unreadable?.goTo();
    return unreadable != null;
  }

  bool goToProblem() {
    if (goToUnreadable()) return true;
    if (view == StartingBalancesView.whoOwesWhom) {
      debtWithoutAmount = debts.firstWhereOrNull(
        (debt) => debt.field.amount == 0,
      );
      debtWithoutAmount?.field.goTo();
      if (debtWithoutAmount != null) return true;
    }
    if (!_participants.any(isTooLarge)) return false;
    final focus = switch (view) {
      StartingBalancesView.balances => typedBalanceOf(auto!).autoFocus,
      StartingBalancesView.whoOwesWhom => debts.last.field.focus,
    }..requestFocus();
    Scrollable.ensureVisible(focus.context!);
    return true;
  }

  void dispose() {
    for (final typed in _typedByParticipant.values) {
      typed.dispose();
    }
    for (final debt in debts) {
      debt.field.dispose();
    }
  }
}
