import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/refusal.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'ask_first.dart';
import 'conversion_examples.dart';
import 'conversion_rate_field.dart';
import 'currency_field.dart';
import 'currency_panel.dart';
import 'delete_button.dart';
import 'form_page.dart';
import 'save_and_close.dart';
import 'saved_data.dart';
import 'typed_participant.dart';
import 'typed_participant_list.dart';
import 'typed_rate.dart';

enum _Problem { notSaved, notDeleted }

class GroupSettingsScreen extends StatefulWidget {
  const GroupSettingsScreen({
    super.key,
    required this.savedData,
    required this.groupId,
    this.addsParticipant = false,
    required this.onDeleted,
  });

  final SavedData savedData;
  final int groupId;
  final bool addsParticipant;
  final VoidCallback onDeleted;

  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {
  late final _groupAtStart = _latestGroup;

  late final _name = TextEditingController(text: _groupAtStart.name);
  final _nameFocus = FocusNode();
  late var _currency = _groupAtStart.currency;
  final _rate = TypedRate();
  late final _participants = [
    for (final participant in _groupAtStart.participants)
      TypedParticipant(savedId: participant.id, name: participant.name),
  ];
  TypedParticipant? _you;

  late final List<Object?> _contentAtStart;
  var _isNameMissing = false;
  RefusalReason? _rateProblem;
  ParticipantProblem? _participantProblem;
  _Problem? _problem;
  var _isSaving = false;

  Group get _latestGroup => widget.savedData.groupWithId(widget.groupId);

  List<Object?> get _content => [
    _name.text.trim(),
    _currency,
    _you,
    for (final participant in _participants)
      if (!participant.isEmptyNewRow) (participant, participant.name),
  ];

  @override
  void initState() {
    super.initState();
    _you = _participants
        .where((participant) => participant.savedId == _groupAtStart.youId)
        .firstOrNull;
    _contentAtStart = _content;
    if (widget.addsParticipant) _addParticipant();
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    _rate.dispose();
    for (final participant in _participants) {
      participant.dispose();
    }
    super.dispose();
  }

  void _change([VoidCallback? change]) => setState(() {
    change?.call();
    _isNameMissing = false;
    _rateProblem = null;
    _participantProblem = null;
    _problem = null;
  });

  void _addParticipant() {
    final participant = TypedParticipant();
    _change(() => _participants.add(participant));
    participant.focus.requestFocus();
  }

  void _removeParticipant(TypedParticipant participant) {
    final savedId = participant.savedId;
    if (savedId != null && _latestGroup.isInRecords(savedId)) {
      _change();
      setState(
        () => _participantProblem = (
          participant: participant,
          reason: RefusalReason.participantInUse,
        ),
      );
      return;
    }
    _change(() {
      if (participant == _you) _you = null;
      _participants.remove(participant);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => participant.dispose());
  }

  Future<void> _chooseCurrency() async {
    if (_isSaving) return;
    final choice = await showCurrencyPanel(context, chosenCode: _currency.code);
    if (choice == null || choice.code == _currency.code || !mounted) return;
    final saved = _groupAtStart.currency;
    _change(() {
      _currency = choice.code == saved.code ? saved : choice;
      _rate.start(from: saved, to: _currency);
    });
    if (_needsRate) _rate.focus.requestFocus();
  }

  bool get _needsRate =>
      _groupAtStart.hasRecords && _currency != _groupAtStart.currency;

  ({String left, String right}) get _unitNames => _rate.unitNames(
    AppLocalizations.of(context),
    from: _groupAtStart.currency,
    to: _currency,
  );

  bool get _keepsNumbers {
    final rate = _rate.rate;
    return rate != null && _groupAtStart.keepsNumbersIn(_currency, rate);
  }

  Group _inTypedCurrency(Group group) {
    if (!_needsRate) return group.changeCurrency(_currency);
    final rate = _rate.rate;
    if (rate == null) {
      throw const ChangeRefusedException(RefusalReason.rateNotPositive);
    }
    return group.changeCurrency(_currency, rate: rate);
  }

  Group? get _convertedGroup {
    try {
      return _inTypedCurrency(_groupAtStart);
    } on ChangeRefusedException {
      return null;
    }
  }

  Future<bool> _confirmConversion() {
    final texts = AppLocalizations.of(context);
    final (:left, :right) = _unitNames;
    return askFirst(
      context,
      question: texts.convertQuestion,
      explanation: texts.convertExplanation(
        '1 $left = ${_rate.shownRate} $right',
      ),
      no: texts.cancel,
      yes: texts.convert,
    );
  }

  Group? _typedGroup() {
    Group group;
    try {
      group = _latestGroup.rename(_name.text);
    } on ChangeRefusedException {
      setState(() => _isNameMissing = true);
      _nameFocus.requestFocus();
      return null;
    }
    try {
      group = _inTypedCurrency(group);
    } on ChangeRefusedException catch (refusal) {
      setState(() => _rateProblem = refusal.reason);
      _rate.focus.requestFocus();
      return null;
    }
    try {
      group = group.keepParticipants({
        for (final participant in _participants)
          ?participant.savedId: participant.name,
      });
    } on ChangeRefusedException catch (refusal) {
      _explain(
        refusal,
        _participants.firstWhere(
          (participant) => participant.savedId == refusal.participantId,
        ),
      );
      return null;
    }
    var youId = _you?.savedId;
    for (final participant in _participants) {
      if (participant.savedId != null) continue;
      try {
        group = group.addParticipant(participant.name);
      } on ChangeRefusedException catch (refusal) {
        _explain(refusal, participant);
        return null;
      }
      if (participant == _you) youId = group.participants.last.id;
    }
    return group.chooseYou(youId);
  }

  void _explain(ChangeRefusedException refusal, TypedParticipant participant) {
    setState(
      () => _participantProblem = (
        participant: participant,
        reason: refusal.reason,
      ),
    );
    participant.focus.requestFocus();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    _change();
    final group = _typedGroup();
    if (group == null) return;
    if (_needsRate && !_latestGroup.convertsExactly(_currency, _rate.rate!)) {
      final converts = await _confirmConversion();
      if (!converts || !mounted || _isSaving) return;
    }
    setState(() => _isSaving = true);
    final isSaved = await saveAndClose(
      context,
      savedData: widget.savedData,
      group: group,
      message: AppLocalizations.of(context).groupSaved,
    );
    if (isSaved || !mounted) return;
    setState(() {
      _problem = _Problem.notSaved;
      _isSaving = false;
    });
  }

  Future<void> _delete() async {
    final texts = AppLocalizations.of(context);
    final group = _latestGroup;
    final deletes = await askFirst(
      context,
      question: texts.deleteGroupQuestion(group.name),
      explanation: switch ((group.expenses.length, group.repayments.length)) {
        (0, 0) => texts.cannotBeUndone,
        (final expenseCount, 0) => texts.deletesExpenses(expenseCount),
        (0, final repaymentCount) => texts.deletesRepayments(repaymentCount),
        (final expenseCount, final repaymentCount) =>
          texts.deletesExpensesAndRepayments(expenseCount, repaymentCount),
      },
      no: texts.cancel,
      yes: texts.delete,
    );
    if (!deletes || !mounted || _isSaving) return;
    _change();
    setState(() => _isSaving = true);
    try {
      await widget.savedData.deleteGroup(widget.groupId);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _problem = _Problem.notDeleted;
        _isSaving = false;
      });
      return;
    }
    if (mounted) widget.onDeleted();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return FormPage(
      title: texts.groupSettings,
      saveLabel: texts.save,
      onSave: _save,
      isSaving: _isSaving,
      hasChanges: !listEquals(_content, _contentAtStart),
      discardQuestion: texts.discardChanges,
      problem: switch (_problem) {
        _Problem.notSaved => texts.groupNotSaved,
        _Problem.notDeleted => texts.groupNotDeleted,
        null => null,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            focusNode: _nameFocus,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => _change(),
            decoration: InputDecoration(
              labelText: texts.groupName,
              errorText: _isNameMissing ? texts.groupNameEmpty : null,
            ),
          ),
          const SizedBox(height: 16),
          CurrencyField(currency: _currency, onTap: _chooseCurrency),
          if (_needsRate) ...[
            const SizedBox(height: 16),
            ConversionRateField(
              controller: _rate.controller,
              focus: _rate.focus,
              unitNames: _unitNames,
              problem: switch (_rateProblem) {
                null => null,
                RefusalReason.amountTooLarge => texts.rateTooLarge(
                  AmountFormat(_currency).largest,
                ),
                _ => texts.rateNotUsable(_rate.example),
              },
              onChanged: _change,
              onSwap: () => _change(_rate.swap),
            ),
            if (_convertedGroup case final converted?)
              ConversionExamples(
                before: _groupAtStart,
                after: converted,
                keepsNumbers: _keepsNumbers,
              ),
          ],
          const SizedBox(height: 24),
          TypedParticipantList(
            participants: _participants,
            you: _you,
            problem: _participantProblem,
            onChanged: _change,
            onAdd: _addParticipant,
            onRemove: _removeParticipant,
            onYouChanged: (participant) => _change(() => _you = participant),
          ),
          const SizedBox(height: 16),
          DeleteButton(label: texts.deleteGroup, onPressed: _delete),
        ],
      ),
    );
  }
}
