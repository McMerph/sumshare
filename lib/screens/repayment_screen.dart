import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/group_record.dart';
import '../domain/suggested_repayments.dart';
import '../l10n/app_localizations.dart';
import 'amount_field.dart';
import 'amount_format.dart';
import 'ask_first.dart';
import 'delete_button.dart';
import 'field_and_date.dart';
import 'form_page.dart';
import 'large_amount_field.dart';
import 'note_field.dart';
import 'overpayment_warning.dart';
import 'participant_field.dart';
import 'save_and_close.dart';
import 'saved_data.dart';
import 'shown_date.dart';

class RepaymentScreen extends StatefulWidget {
  const RepaymentScreen({
    super.key,
    required this.savedData,
    required this.groupId,
    this.repaymentId,
    this.suggestion,
  });

  final SavedData savedData;
  final int groupId;

  final int? repaymentId;
  final SuggestedRepayment? suggestion;

  @override
  State<RepaymentScreen> createState() => _RepaymentScreenState();
}

enum _Problem { amountMissing, notSaved, notDeleted }

class _RepaymentScreenState extends State<RepaymentScreen> {
  late final _groupAtStart = _latestGroup;
  late final _amounts = AmountFormat(_groupAtStart.currency);

  late final _amount = AmountField(_amounts);
  final _note = TextEditingController();
  late int _fromId;
  late int _toId;
  var _date = today;

  late final List<Object?> _contentAtStart;
  _Problem? _problem;
  var _isSaving = false;

  Group get _latestGroup => widget.savedData.groupWithId(widget.groupId);

  List<Object?> get _content => [
    _amount.amount ?? _amount.text,
    _fromId,
    _toId,
    _note.text.trim(),
    _date,
  ];

  @override
  void initState() {
    super.initState();
    if (widget.repaymentId case final id?) {
      _fillInSaved(_groupAtStart.repaymentWithId(id));
    } else {
      _fillInNew(widget.suggestion);
    }
    _contentAtStart = _content;
  }

  void _fillInSaved(Repayment repayment) {
    _amount.show(repayment.amount);
    _fromId = repayment.fromId;
    _toId = repayment.toId;
    _note.text = repayment.note;
    _date = repayment.date;
  }

  void _fillInNew(SuggestedRepayment? suggestion) {
    final pair = suggestion ?? _groupAtStart.suggestedRepayments.firstOrNull;
    final participants = _groupAtStart.participants;
    _fromId = pair?.fromId ?? participants[0].id;
    _toId = pair?.toId ?? participants[1].id;
    if (suggestion != null) _amount.show(suggestion.amount);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _change([VoidCallback? change]) => setState(() {
    change?.call();
    _problem = null;
  });

  void _changeDirection() => _change(() {
    final oldFromId = _fromId;
    _fromId = _toId;
    _toId = oldFromId;
  });

  Future<void> _save() async {
    if (_isSaving) return;
    _change();
    final texts = AppLocalizations.of(context);
    final amount = _amount.amount;
    if (amount == null || amount == 0) {
      setState(() => _problem = _Problem.amountMissing);
      _amount.goTo();
      return;
    }
    final overpayment = _latestGroup.overpaymentOf(
      fromId: _fromId,
      toId: _toId,
      amount: amount,
      editedRepaymentId: widget.repaymentId,
    );
    if (overpayment != null) {
      final isConfirmed = await confirmOverpayment(
        context,
        group: _groupAtStart,
        overpayment: overpayment,
        fromId: _fromId,
        toId: _toId,
        amount: amount,
        amounts: _amounts,
      );
      if (!mounted) return;
      if (!isConfirmed) {
        _amount.goTo();
        return;
      }
    }
    await _store(
      _groupWithRepayment(amount),
      message: texts.repaymentSaved,
      problem: _Problem.notSaved,
    );
  }

  Group _groupWithRepayment(int amount) => switch (widget.repaymentId) {
    null => _latestGroup.addRepayment(
      fromId: _fromId,
      toId: _toId,
      amount: amount,
      date: _date,
      note: _note.text,
    ),
    final id => _latestGroup.editRepayment(
      id,
      fromId: _fromId,
      toId: _toId,
      amount: amount,
      date: _date,
      note: _note.text,
    ),
  };

  Future<void> _delete(int repaymentId) async {
    final texts = AppLocalizations.of(context);
    final deletes = await askFirst(
      context,
      question: texts.deleteRepaymentQuestion,
      explanation: texts.deleteExplanation(
        _amounts.format(_groupAtStart.repaymentWithId(repaymentId).amount),
      ),
      no: texts.cancel,
      yes: texts.delete,
    );
    if (!deletes || !mounted || _isSaving) return;
    _change();
    await _store(
      _latestGroup.deleteRepayment(repaymentId),
      message: texts.repaymentDeleted,
      problem: _Problem.notDeleted,
    );
  }

  Future<void> _store(
    Group group, {
    required String message,
    required _Problem problem,
  }) async {
    setState(() => _isSaving = true);
    final isSaved = await saveAndClose(
      context,
      savedData: widget.savedData,
      group: group,
      message: message,
    );
    if (isSaved || !mounted) return;
    setState(() {
      _problem = problem;
      _isSaving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final isNew = widget.repaymentId == null;
    final isReadOnly = _groupAtStart.isArchived;
    return FormPage(
      title: isReadOnly
          ? texts.repayment
          : isNew
          ? texts.newRepayment
          : texts.editRepayment,
      saveLabel: texts.save,
      onSave: isReadOnly ? null : _save,
      isSaving: _isSaving,
      hasChanges: !listEquals(_content, _contentAtStart),
      discardQuestion: isNew ? texts.discardRepayment : texts.discardChanges,
      problem: switch (_problem) {
        _Problem.notSaved => texts.repaymentNotSaved,
        _Problem.notDeleted => texts.repaymentNotDeleted,
        _ => null,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LargeAmountField(
            field: _amount,
            amounts: _amounts,
            problem:
                _amount.problemIn(texts) ??
                (_problem == _Problem.amountMissing
                    ? texts.amountMissing
                    : null),
            autofocus: isNew && widget.suggestion == null,
            onChanged: _change,
          ),
          const SizedBox(height: 16),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  spacing: 8,
                  children: [
                    ParticipantField(
                      label: texts.repaymentFrom,
                      group: _groupAtStart,
                      chosenId: _fromId,
                      leftOutId: _toId,
                      onChosen: (id) => _change(() => _fromId = id),
                    ),
                    ParticipantField(
                      label: texts.repaymentTo,
                      group: _groupAtStart,
                      chosenId: _toId,
                      leftOutId: _fromId,
                      onChosen: (id) => _change(() => _toId = id),
                    ),
                  ],
                ),
              ),
              if (!isReadOnly)
                IconButton(
                  onPressed: _changeDirection,
                  tooltip: texts.changeDirection,
                  icon: const Icon(Icons.swap_vert),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FieldAndDate(
            field: NoteField(
              controller: _note,
              showsAllLines: isReadOnly,
              onChanged: _change,
            ),
            date: _date,
            onDateChosen: (date) => _change(() => _date = date),
          ),
          if (widget.repaymentId case final id? when !isReadOnly) ...[
            const SizedBox(height: 16),
            DeleteButton(
              label: texts.deleteRepayment,
              onPressed: () => _delete(id),
            ),
          ],
        ],
      ),
    );
  }
}
