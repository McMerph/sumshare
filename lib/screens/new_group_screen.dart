import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/group_currency.dart';
import '../domain/refusal.dart';
import '../l10n/app_localizations.dart';
import 'currency_field.dart';
import 'currency_panel.dart';
import 'form_page.dart';
import 'group_screen.dart';
import 'region_currency.dart';
import 'saved_data.dart';
import 'typed_participant.dart';
import 'typed_participant_list.dart';

class NewGroupScreen extends StatefulWidget {
  const NewGroupScreen({super.key, required this.savedData});

  final SavedData savedData;

  @override
  State<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends State<NewGroupScreen> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  late final _participants = [
    TypedParticipant(name: widget.savedData.lastYouName ?? ''),
    TypedParticipant(),
  ];
  late TypedParticipant? _you = _participants.first;
  var _isYouChosen = false;
  GroupCurrency _currency = regionCurrency?.forGroup ?? noCurrency;

  late final List<Object?> _contentAtStart;
  var _isNameMissing = false;
  ParticipantProblem? _participantProblem;
  var _hasSaveFailed = false;
  var _isSaving = false;

  @override
  void initState() {
    super.initState();
    _contentAtStart = _content;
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

  Iterable<TypedParticipant> get _participantsToSave => _participants.where(
    (participant) =>
        !participant.isEmptyNewRow || (_isYouChosen && participant == _you),
  );

  List<Object?> get _content => [
    _name.text.trim(),
    _currency,
    for (final participant in _participantsToSave) ...[
      participant.name,
      participant == _you,
    ],
  ];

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
      group = Group.create(
        id: widget.savedData.nextGroupId,
        name: _name.text,
        currency: _currency,
      );
    } on ChangeRefusedException {
      setState(() => _isNameMissing = true);
      _nameFocus.requestFocus();
      return null;
    }
    for (final participant in _participantsToSave) {
      try {
        group = group.addParticipant(participant.name);
      } on ChangeRefusedException catch (refusal) {
        setState(
          () => _participantProblem = (
            participant: participant,
            reason: refusal.reason,
          ),
        );
        participant.focus.requestFocus();
        return null;
      }
      if (participant == _you) {
        group = group.chooseYou(group.participants.last.id);
      }
    }
    return group;
  }

  Future<void> _create() async {
    if (_isSaving) return;
    _change();
    final group = _typedGroup();
    if (group == null) return;
    setState(() => _isSaving = true);
    try {
      await widget.savedData.saveGroup(group);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _hasSaveFailed = true;
        _isSaving = false;
      });
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) =>
            GroupScreen(savedData: widget.savedData, groupId: group.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return FormPage(
      title: texts.newGroup,
      saveLabel: texts.create,
      onSave: _create,
      isSaving: _isSaving,
      hasChanges: !listEquals(_content, _contentAtStart),
      discardQuestion: texts.discardGroup,
      problem: _hasSaveFailed ? texts.groupNotSaved : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            focusNode: _nameFocus,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _change(),
            onEditingComplete: () => _participants.isEmpty
                ? _nameFocus.nextFocus()
                : _participants.first.focus.requestFocus(),
            decoration: InputDecoration(
              labelText: texts.groupName,
              hintText: texts.groupNameExample,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              errorText: _isNameMissing ? texts.groupNameEmpty : null,
            ),
          ),
          const SizedBox(height: 16),
          CurrencyField(currency: _currency, onTap: _chooseCurrency),
          const SizedBox(height: 24),
          TypedParticipantList(
            participants: _participants,
            you: _you,
            problem: _participantProblem,
            onChanged: _change,
            onAdd: _addParticipant,
            onRemove: _removeParticipant,
            onYouChanged: (participant) => _change(() {
              _you = participant;
              _isYouChosen = true;
            }),
          ),
        ],
      ),
    );
  }
}
