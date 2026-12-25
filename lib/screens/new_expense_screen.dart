import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/calendar_date.dart';
import '../domain/expense.dart';
import '../domain/group.dart';
import '../domain/refusal.dart';
import '../l10n/app_localizations.dart';
import 'amount_field.dart';
import 'amount_format.dart';
import 'form_page.dart';
import 'large_amount.dart';
import 'leftover_explanation.dart';
import 'participant_dot.dart';
import 'payer_chips.dart';
import 'payer_row.dart';
import 'problem_text.dart';
import 'saved_data.dart';
import 'section_heading.dart';
import 'shared_by_list.dart';
import 'shown_date.dart';
import 'shown_name.dart';
import 'title_and_date.dart';

class NewExpenseScreen extends StatefulWidget {
  const NewExpenseScreen({
    super.key,
    required this.savedData,
    required this.groupId,
  });

  final SavedData savedData;
  final int groupId;

  @override
  State<NewExpenseScreen> createState() => _NewExpenseScreenState();
}

enum _Problem { amountMissing, titleEmpty, nobodyShares, notSaved }

class _NewExpenseScreenState extends State<NewExpenseScreen> {
  final _title = TextEditingController();
  final _titleFocus = FocusNode();
  final _note = TextEditingController();
  final _sharedByKey = GlobalKey();
  final _onlyAmount = AmountField();
  late final _fieldByParticipantId = {
    for (final participant in _group.participants)
      participant.id: AmountField(),
  };

  var _date = today;
  late var _payerId = _group.youId ?? _group.participants.first.id;
  var _severalPaid = false;
  late var _sharedByIds = _everyoneIds;

  late final List<Object?> _contentAtStart;
  _Problem? _problem;
  var _isSaving = false;

  Group get _group => widget.savedData.groupWithId(widget.groupId);

  AmountFormat get _amounts => AmountFormat(_group.currency);

  Set<int> get _everyoneIds => {
    for (final participant in _group.participants) participant.id,
  };

  Map<int, AmountField> get _usedFieldByPayerId =>
      _severalPaid ? _fieldByParticipantId : {_payerId: _onlyAmount};

  AmountField? get _unreadableField => _usedFieldByPayerId.values
      .firstWhereOrNull((field) => _amounts.parse(field.text) == null);

  List<Contribution> get _contributions => [
    for (final MapEntry(key: payerId, value: field)
        in _usedFieldByPayerId.entries)
      if (_amounts.parse(field.text) case final amount? when amount > 0)
        Contribution(payerId: payerId, amount: amount),
  ];

  List<Object?> get _content => [
    _title.text.trim(),
    _note.text.trim(),
    _date,
    for (final MapEntry(key: payerId, value: field)
        in _usedFieldByPayerId.entries) ...[payerId, field.text.trim()],
    for (final participantId in _everyoneIds)
      _sharedByIds.contains(participantId),
  ];

  @override
  void initState() {
    super.initState();
    _contentAtStart = _content;
  }

  @override
  void dispose() {
    _title.dispose();
    _titleFocus.dispose();
    _note.dispose();
    for (final field in [_onlyAmount, ..._fieldByParticipantId.values]) {
      field.dispose();
    }
    super.dispose();
  }

  void _change([VoidCallback? change]) => setState(() {
    change?.call();
    _problem = null;
  });

  Future<void> _chooseDate() async {
    final choice = await showDatePicker(
      context: context,
      initialDate: DateTime(_date.year, _date.month, _date.day),
      currentDate: DateTime(today.year, today.month, today.day),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (choice != null && mounted) {
      _change(() => _date = CalendarDate.of(choice));
    }
  }

  void _switchPayers() {
    if (_unreadableField case final field?) {
      field.focus.requestFocus();
      return;
    }
    final contributions = _contributions;
    _change(() {
      if (_severalPaid) {
        if (contributions.isNotEmpty) _payerId = contributions.first.payerId;
        _onlyAmount.controller.text = contributions.isEmpty
            ? ''
            : _amounts.formatForField(totalOf(contributions));
      } else {
        for (final MapEntry(key: payerId, value: field)
            in _fieldByParticipantId.entries) {
          field.controller.text = payerId == _payerId ? _onlyAmount.text : '';
        }
      }
      _severalPaid = !_severalPaid;
    });
  }

  void _switchSharing(int participantId) => _change(
    () => _sharedByIds = _sharedByIds.contains(participantId)
        ? _sharedByIds.difference({participantId})
        : {..._sharedByIds, participantId},
  );

  Group? _groupWithExpense() {
    if (_unreadableField case final field?) {
      field.focus.requestFocus();
      return null;
    }
    if (_contributions.isEmpty) {
      setState(() => _problem = _Problem.amountMissing);
      _usedFieldByPayerId.values.first.focus.requestFocus();
      return null;
    }
    try {
      return _group.addExpense(
        title: _title.text,
        date: _date,
        note: _note.text,
        contributions: _contributions,
        sharedByIds: _sharedByIds,
      );
    } on ChangeRefusedException catch (refusal) {
      switch (refusal.reason) {
        case RefusalReason.titleEmpty:
          setState(() => _problem = _Problem.titleEmpty);
          _titleFocus.requestFocus();
        case RefusalReason.nobodyShares:
          setState(() => _problem = _Problem.nobodyShares);
          Scrollable.ensureVisible(_sharedByKey.currentContext!);
        default:
          rethrow;
      }
      return null;
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    _change();
    final group = _groupWithExpense();
    if (group == null) return;
    setState(() => _isSaving = true);
    try {
      await widget.savedData.saveGroup(group);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _problem = _Problem.notSaved;
        _isSaving = false;
      });
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(AppLocalizations.of(context).expenseSaved),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final group = _group;
    final amounts = _amounts;
    final total = totalOf(_contributions);
    final split = _sharedByIds.isEmpty
        ? null
        : group.splitOfNewExpense(total: total, sharedByIds: _sharedByIds);
    final amountProblem = _unreadableField != null
        ? texts.amountUnreadable(amounts.example)
        : _problem == _Problem.amountMissing
        ? texts.amountMissing
        : null;
    return FormPage(
      title: texts.newExpense,
      saveLabel: texts.save,
      onSave: _save,
      isSaving: _isSaving,
      hasChanges: !listEquals(_content, _contentAtStart),
      discardQuestion: texts.discardExpense,
      problem: _problem == _Problem.notSaved ? texts.expenseNotSaved : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LargeAmount(
            amounts: amounts,
            field: _severalPaid ? null : _onlyAmount,
            total: total,
            onChanged: _change,
            onSubmitted: _titleFocus.requestFocus,
          ),
          if (amountProblem != null) Center(child: ProblemText(amountProblem)),
          const SizedBox(height: 16),
          TitleAndDate(
            title: TextField(
              controller: _title,
              focusNode: _titleFocus,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _change(),
              decoration: InputDecoration(
                labelText: texts.expenseTitle,
                errorText: _problem == _Problem.titleEmpty
                    ? texts.expenseTitleEmpty
                    : null,
              ),
            ),
            date: Tooltip(
              message: texts.date,
              child: TextButton(
                onPressed: _chooseDate,
                child: Text(shownDate(_date, texts)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _note,
            minLines: 1,
            maxLines: 4,
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onChanged: (_) => _change(),
            decoration: InputDecoration(labelText: texts.note),
          ),
          const SizedBox(height: 16),
          SectionHeading(
            title: texts.paidBy,
            action: _severalPaid
                ? texts.onePersonPaid
                : texts.severalPeoplePaid,
            onAction: _switchPayers,
          ),
          if (_severalPaid)
            for (final (position, participant) in group.participants.indexed)
              PayerRow(
                name: shownName(participant, group: group, texts: texts),
                dot: ParticipantDot(
                  name: participant.name,
                  position: position,
                  isColored:
                      (amounts.parse(
                            _fieldByParticipantId[participant.id]!.text,
                          ) ??
                          0) >
                      0,
                ),
                field: _fieldByParticipantId[participant.id]!,
                amounts: amounts,
                isLast: position == group.participants.length - 1,
                onChanged: _change,
              )
          else
            PayerChips(
              group: group,
              payerId: _payerId,
              onTap: (participantId) => _change(() => _payerId = participantId),
            ),
          const SizedBox(height: 16),
          SectionHeading(
            key: _sharedByKey,
            title: texts.sharedBy,
            action: _sharedByIds.length == group.participants.length
                ? texts.clear
                : texts.selectEveryone,
            onAction: () => _change(
              () => _sharedByIds =
                  _sharedByIds.length == group.participants.length
                  ? {}
                  : _everyoneIds,
            ),
          ),
          SharedByList(
            group: group,
            total: total,
            split: split,
            amounts: amounts,
            onTap: _switchSharing,
          ),
          if (split == null) ...[
            const SizedBox(height: 8),
            _problem == _Problem.nobodyShares
                ? ProblemText(texts.nobodyShares)
                : Text(texts.nobodyShares),
          ] else if (split.takesLeftoverIds.isNotEmpty) ...[
            const SizedBox(height: 8),
            LeftoverExplanation(
              group: group,
              total: total,
              split: split,
              amounts: amounts,
            ),
          ],
        ],
      ),
    );
  }
}
