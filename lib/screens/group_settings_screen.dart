import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/refusal.dart';
import '../l10n/app_localizations.dart';
import 'currency_field.dart';
import 'currency_panel.dart';
import 'form_page.dart';
import 'save_and_close.dart';
import 'saved_data.dart';
import 'typed_participant.dart';
import 'typed_participant_list.dart';

class GroupSettingsScreen extends StatefulWidget {
  const GroupSettingsScreen({
    super.key,
    required this.savedData,
    required this.groupId,
    this.addsParticipant = false,
  });

  final SavedData savedData;
  final int groupId;
  final bool addsParticipant;

  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {
  late final _groupAtStart = _latestGroup;

  late final _name = TextEditingController(text: _groupAtStart.name);
  final _nameFocus = FocusNode();
  late var _currency = _groupAtStart.currency;
  late final _participants = [
    for (final participant in _groupAtStart.participants)
      TypedParticipant(savedId: participant.id, name: participant.name),
  ];
  TypedParticipant? _you;

  late final List<Object?> _contentAtStart;
  var _isNameMissing = false;
  ParticipantProblem? _participantProblem;
  var _hasSaveFailed = false;
  var _isSaving = false;

  Group get _latestGroup => widget.savedData.groupWithId(widget.groupId);

  Iterable<TypedParticipant> get _participantsToSave => _participants.where(
    (participant) => !participant.isEmptyNewRow || participant == _you,
  );

  List<Object?> get _content => [
    _name.text.trim(),
    _currency,
    for (final participant in _participantsToSave) ...[
      participant.savedId,
      participant.name,
      participant == _you,
    ],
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
    for (final participant in _participants) {
      participant.dispose();
    }
    super.dispose();
  }

  void _change([VoidCallback? change]) => setState(() {
    change?.call();
    _isNameMissing = false;
    _participantProblem = null;
    _hasSaveFailed = false;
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
    if (choice != null && mounted) _change(() => _currency = choice);
  }

  Group? _typedGroup() {
    Group group;
    try {
      group = _latestGroup.rename(_name.text).changeCurrency(_currency);
    } on ChangeRefusedException {
      setState(() => _isNameMissing = true);
      _nameFocus.requestFocus();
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
    for (final participant in _participantsToSave) {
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
    setState(() => _isSaving = true);
    final isSaved = await saveAndClose(
      context,
      savedData: widget.savedData,
      group: group,
      message: AppLocalizations.of(context).groupSaved,
    );
    if (isSaved || !mounted) return;
    setState(() {
      _hasSaveFailed = true;
      _isSaving = false;
    });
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
      problem: _hasSaveFailed ? texts.groupNotSaved : null,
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
          CurrencyField(
            currency: _currency,
            lockedReason: _groupAtStart.hasRecords
                ? texts.currencyLocked
                : null,
            onTap: _chooseCurrency,
          ),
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
        ],
      ),
    );
  }
}
