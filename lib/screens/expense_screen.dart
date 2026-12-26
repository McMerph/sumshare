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
import 'ask_first.dart';
import 'form_page.dart';
import 'large_amount.dart';
import 'leftover_explanation.dart';
import 'participant_dot.dart';
import 'payer_row.dart';
import 'problem_text.dart';
import 'saved_data.dart';
import 'section_heading.dart';
import 'shared_by_list.dart';
import 'show_message.dart';
import 'shown_date.dart';
import 'shown_name.dart';
import 'title_and_date.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({
    super.key,
    required this.savedData,
    required this.groupId,
    this.expenseId,
  });

  final SavedData savedData;
  final int groupId;

  final int? expenseId;

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

enum _Problem { amountMissing, titleEmpty, nobodyShares, notSaved, notDeleted }

class _ExpenseScreenState extends State<ExpenseScreen> {
  final _title = TextEditingController();
  final _titleFocus = FocusNode();
  final _note = TextEditingController();
  final _sharedByKey = GlobalKey();
  late final _paidFieldByParticipantId = {
    for (final participant in _groupAtStart.participants)
      participant.id: AmountField(_amounts),
  };

  var _date = today;
  late var _sharedByIds = _everyoneIds;

  late final List<Object?> _contentAtStart;
  _Problem? _problem;
  var _isSaving = false;

  late final _groupAtStart = _latestGroup;
  late final _amounts = AmountFormat(_groupAtStart.currency);

  Group get _latestGroup => widget.savedData.groupWithId(widget.groupId);

  Set<int> get _everyoneIds => {
    for (final participant in _groupAtStart.participants) participant.id,
  };

  int get _defaultPayerId =>
      _groupAtStart.youId ?? _groupAtStart.participants.first.id;

  AmountField get _firstPayerField =>
      _paidFieldByParticipantId[_contributions.firstOrNull?.payerId ??
          _defaultPayerId]!;

  AmountField? get _unreadableField => _paidFieldByParticipantId.values
      .firstWhereOrNull((field) => field.amount == null);

  List<Contribution> get _contributions => [
    for (final MapEntry(key: payerId, value: field)
        in _paidFieldByParticipantId.entries)
      if (field.amount case final amount? when amount > 0)
        Contribution(payerId: payerId, amount: amount),
  ];

  List<Object?> get _content => [
    _title.text.trim(),
    _note.text.trim(),
    _date,
    for (final MapEntry(key: payerId, value: field)
        in _paidFieldByParticipantId.entries)
      if (field.text.trim() case final text when text.isNotEmpty) ...[
        payerId,
        field.amount ?? text,
      ],
    for (final participantId in _everyoneIds)
      _sharedByIds.contains(participantId),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.expenseId case final id?) {
      _fillIn(_groupAtStart.expenseWithId(id));
    }
    _contentAtStart = _content;
  }

  void _fillIn(Expense expense) {
    _title.text = expense.title;
    _note.text = expense.note;
    _date = expense.date;
    _sharedByIds = expense.shareByParticipantId.keys.toSet();
    for (final contribution in expense.contributions) {
      _paidFieldByParticipantId[contribution.payerId]!.show(
        contribution.amount,
      );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _titleFocus.dispose();
    _note.dispose();
    for (final field in _paidFieldByParticipantId.values) {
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

  void _showAmountKeyboard() => _firstPayerField.focus.context
      ?.findAncestorStateOfType<EditableTextState>()
      ?.requestKeyboard();

  void _goTo(AmountField field) {
    field.focus.requestFocus();
    Scrollable.ensureVisible(field.focus.context!);
  }

  String? _amountProblemOf(int participantId) {
    final texts = AppLocalizations.of(context);
    final field = _paidFieldByParticipantId[participantId]!;
    if (field.isTooLarge) {
      return texts.amountTooLarge(_amounts.largest);
    }
    if (field.amount == null) {
      return texts.amountUnreadable(_amounts.example);
    }
    return _problem == _Problem.amountMissing &&
            participantId == _defaultPayerId
        ? texts.amountMissing
        : null;
  }

  void _switchSharing(int participantId) => _change(
    () => _sharedByIds = _sharedByIds.contains(participantId)
        ? _sharedByIds.difference({participantId})
        : {..._sharedByIds, participantId},
  );

  Group? _groupWithExpense() {
    if (_unreadableField case final field?) {
      _goTo(field);
      return null;
    }
    if (_contributions.isEmpty) {
      setState(() => _problem = _Problem.amountMissing);
      _goTo(_firstPayerField);
      return null;
    }
    try {
      return switch (widget.expenseId) {
        null => _latestGroup.addExpense(
          title: _title.text,
          date: _date,
          note: _note.text,
          contributions: _contributions,
          sharedByIds: _sharedByIds,
        ),
        final id => _latestGroup.editExpense(
          id,
          title: _title.text,
          date: _date,
          note: _note.text,
          contributions: _contributions,
          sharedByIds: _sharedByIds,
        ),
      };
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
    await _store(
      group,
      message: AppLocalizations.of(context).expenseSaved,
      problem: _Problem.notSaved,
    );
  }

  Future<void> _delete(int expenseId) async {
    final texts = AppLocalizations.of(context);
    final expense = _groupAtStart.expenseWithId(expenseId);
    final deletes = await askFirst(
      context,
      question: texts.deleteExpenseQuestion(expense.title),
      explanation: texts.deleteExpenseExplanation(
        _amounts.format(expense.total),
      ),
      no: texts.cancel,
      yes: texts.delete,
    );
    if (!deletes || !mounted || _isSaving) return;
    _change();
    await _store(
      _latestGroup.deleteExpense(expenseId),
      message: texts.expenseDeleted,
      problem: _Problem.notDeleted,
    );
  }

  Future<void> _store(
    Group group, {
    required String message,
    required _Problem problem,
  }) async {
    setState(() => _isSaving = true);
    try {
      await widget.savedData.saveGroup(group);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _problem = problem;
        _isSaving = false;
      });
      return;
    }
    if (!mounted) return;
    showMessage(ScaffoldMessenger.of(context), message);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final group = _groupAtStart;
    final amounts = _amounts;
    final total = totalOf(_contributions);
    final split = _sharedByIds.isEmpty
        ? null
        : group.splitOfExpense(
            editedExpenseId: widget.expenseId,
            total: total,
            sharedByIds: _sharedByIds,
          );
    final isNew = widget.expenseId == null;
    return FormPage(
      title: isNew ? texts.newExpense : texts.editExpense,
      saveLabel: texts.save,
      onSave: _save,
      isSaving: _isSaving,
      hasChanges: !listEquals(_content, _contentAtStart),
      discardQuestion: isNew ? texts.discardExpense : texts.discardChanges,
      problem: switch (_problem) {
        _Problem.notSaved => texts.expenseNotSaved,
        _Problem.notDeleted => texts.expenseNotDeleted,
        _ => null,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LargeAmount(
            amounts: amounts,
            amount: total,
            onTap: _showAmountKeyboard,
          ),
          const SizedBox(height: 16),
          SectionHeading(title: texts.paidBy),
          const SizedBox(height: 8),
          for (final (position, participant) in group.participants.indexed)
            PayerRow(
              name: shownName(participant, group: group, texts: texts),
              dot: ParticipantDot(
                name: participant.name,
                position: position,
                isColored: _contributions.any(
                  (contribution) => contribution.payerId == participant.id,
                ),
              ),
              field: _paidFieldByParticipantId[participant.id]!,
              problem: _amountProblemOf(participant.id),
              autofocus: isNew && participant.id == _defaultPayerId,
              onChanged: _change,
            ),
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
          if (widget.expenseId case final id?) ...[
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => _delete(id),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                child: Text(texts.deleteExpense),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
