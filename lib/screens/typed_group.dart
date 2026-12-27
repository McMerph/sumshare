import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/group_currency.dart';
import '../domain/refusal.dart';
import '../domain/share_balance.dart';
import '../domain/starting_balances.dart';
import 'typed_participant.dart';
import 'typed_participant_list.dart';
import 'typed_rate.dart';
import 'typed_starting_balances.dart';

typedef CheckedGroup = ({Group unconverted, Group converted});

class TypedGroup {
  TypedGroup(this.start, {int? nextForLeftoverId})
    : name = TextEditingController(text: start.name),
      currency = start.currency,
      participants = [
        for (final participant in start.participants)
          TypedParticipant(savedId: participant.id, name: participant.name),
      ] {
    you = participants
        .where((participant) => participant.savedId == start.youId)
        .firstOrNull;
    _nextForLeftover = participants.firstWhereOrNull(
      (participant) => participant.savedId == nextForLeftoverId,
    );
    startingBalances.show({
      for (final participant in participants)
        participant: start
            .participantWithId(participant.savedId!)
            .startingBalance,
    });
    startingBalances.update(you: you);
    _contentAtStart = _content;
  }

  TypedGroup.withEmptyRows(this.start, {required String yourName})
    : name = TextEditingController(),
      currency = start.currency,
      participants = [TypedParticipant(name: yourName), TypedParticipant()] {
    you = participants.first;
    startingBalances.update(you: you);
    _contentAtStart = _content;
  }

  final Group start;

  final TextEditingController name;
  final nameFocus = FocusNode();
  GroupCurrency currency;
  late GroupCurrency currencyOfAmounts = start.currency;
  final rate = TypedRate();
  final List<TypedParticipant> participants;
  TypedParticipant? you;
  TypedParticipant? _nextForLeftover;
  late final startingBalances = TypedStartingBalances(currency, participants);

  late final List<Object?> _contentAtStart;
  bool isNameMissing = false;
  RefusalReason? rateProblem;
  ParticipantProblem? participantProblem;

  List<Object?> get _content => [
    name.text.trim(),
    currency,
    you,
    for (final participant in participants)
      if (!participant.isEmptyNewRow) (participant, participant.name),
    ...startingBalances.content,
  ];

  List<TypedParticipant> get namedParticipants => [
    for (final participant in participants)
      if (participant.name.isNotEmpty) participant,
  ];

  bool get hasChanges => !listEquals(_content, _contentAtStart);

  void update() {
    startingBalances.update(you: you);
    if (needsRate && !_hasAmounts) _changeCurrencyOfAmounts();
    isNameMissing = false;
    rateProblem = null;
    participantProblem = null;
  }

  void addParticipant() => participants.add(TypedParticipant());

  void removeParticipant(TypedParticipant participant) {
    final position = participants.indexOf(participant);
    if (participant == _nextForLeftover) {
      _nextForLeftover = participants[(position + 1) % participants.length];
    }
    if (participant.savedId != null &&
        startingBalances.balanceOf(participant) != 0) {
      if (goToUnreadable()) return;
      _shareBalanceAt(position);
    }
    if (participant == you) you = null;
    startingBalances.remove(participant);
    participants.remove(participant);
    WidgetsBinding.instance.addPostFrameCallback((_) => participant.dispose());
  }

  void _shareBalanceAt(int leavingPosition) {
    final positions = [
      for (final (position, participant) in participants.indexed)
        if (!participant.isEmptyNewRow) position,
    ];
    if (positions.length < 2) return;
    final next = _nextForLeftover;
    final nextPosition = next == null ? 0 : participants.indexOf(next);
    final balanceByParticipant = startingBalances.balanceByParticipant!;
    final shared = shareBalance(
      {
        for (final position in positions)
          position: balanceByParticipant[participants[position]]!,
      },
      leavingId: leavingPosition,
      firstForLeftoverId: positions.firstWhere(
        (position) => position >= nextPosition,
        orElse: () => positions.first,
      ),
    );
    _nextForLeftover = participants[shared.nextForLeftoverId];
    startingBalances.replaceAll({
      ...balanceByParticipant,
      participants[leavingPosition]: 0,
      for (final MapEntry(key: position, value: balance)
          in shared.newBalanceByParticipantId.entries)
        participants[position]: balance,
    });
  }

  bool get needsRate => currency != currencyOfAmounts;

  bool get _hasAmounts => start.hasRecords || startingBalances.hasAmounts;

  void chooseCurrency(GroupCurrency choice) {
    // The saved one can have other decimal places than the same code typed now.
    currency = [
      start.currency,
      currencyOfAmounts,
    ].firstWhere((known) => known.code == choice.code, orElse: () => choice);
    if (_hasAmounts) {
      rate.start(from: currencyOfAmounts, to: currency);
    } else {
      _changeCurrencyOfAmounts();
    }
  }

  void _changeCurrencyOfAmounts() {
    currencyOfAmounts = currency;
    startingBalances.changeCurrency(currency);
  }

  bool get keepsNumbers {
    final typedRate = rate.rate;
    return typedRate != null &&
        Group(
          id: start.id,
          name: '',
          currency: currencyOfAmounts,
        ).keepsNumbersIn(currency, typedRate);
  }

  Group? get convertedStart {
    try {
      return _inChosenCurrency(start);
    } on ChangeRefusedException {
      return null;
    }
  }

  Map<TypedParticipant, int>? get convertedStartingBalances {
    final typedRate = rate.rate;
    final balanceByParticipant = startingBalances.balanceByParticipant;
    if (typedRate == null ||
        !typedRate.isPositive ||
        balanceByParticipant == null) {
      return null;
    }
    try {
      final convertedByPosition = convertStartingBalances(
        {
          for (final (position, participant) in participants.indexed)
            position: balanceByParticipant[participant]!,
        },
        from: currencyOfAmounts,
        to: currency,
        rate: typedRate,
      );
      return {
        for (final (position, participant) in participants.indexed)
          participant: convertedByPosition[position]!,
      };
    } on ChangeRefusedException {
      return null;
    }
  }

  Group _inChosenCurrency(Group group) {
    if (!needsRate) return group.changeCurrency(currency);
    final typedRate = rate.rate;
    if (typedRate == null) {
      throw const ChangeRefusedException(RefusalReason.rateNotPositive);
    }
    return group.changeCurrency(currency, rate: typedRate);
  }

  CheckedGroup? check(Group latest) {
    Group group;
    try {
      group = latest.rename(name.text).setStartingBalances({});
    } on ChangeRefusedException {
      isNameMissing = true;
      nameFocus.requestFocus();
      return null;
    }
    try {
      group = group.keepParticipants({
        for (final participant in participants)
          ?participant.savedId: participant.name,
      });
    } on ChangeRefusedException catch (refusal) {
      explain(
        refusal.reason,
        participants.firstWhere(
          (participant) => participant.savedId == refusal.participantId,
        ),
      );
      return null;
    }
    final idByParticipant = <TypedParticipant, int>{};
    for (final participant in participants) {
      if (participant.savedId case final savedId?) {
        idByParticipant[participant] = savedId;
        continue;
      }
      try {
        group = group.addParticipant(participant.name);
      } on ChangeRefusedException catch (refusal) {
        explain(refusal.reason, participant);
        return null;
      }
      idByParticipant[participant] = group.participants.last.id;
    }
    group = group.chooseYou(idByParticipant[you]);
    if (startingBalances.goToProblem()) return null;
    group = group.changeCurrency(currencyOfAmounts).setStartingBalances({
      for (final MapEntry(key: participant, value: balance)
          in startingBalances.balanceByParticipant!.entries)
        idByParticipant[participant]!: balance,
    });
    try {
      return (unconverted: group, converted: _inChosenCurrency(group));
    } on ChangeRefusedException catch (refusal) {
      rateProblem = refusal.reason;
      rate.focus.requestFocus();
      return null;
    }
  }

  bool goToUnreadable() {
    if (startingBalances.unreadableInHiddenRow case final participant?) {
      explain(RefusalReason.nameEmpty, participant);
      return true;
    }
    return startingBalances.goToUnreadable();
  }

  void explain(RefusalReason reason, TypedParticipant participant) {
    participantProblem = (participant: participant, reason: reason);
    participant.focus.requestFocus();
  }

  void dispose() {
    name.dispose();
    nameFocus.dispose();
    rate.dispose();
    startingBalances.dispose();
    for (final participant in participants) {
      participant.dispose();
    }
  }
}
