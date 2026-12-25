import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../currencies/find_currency.dart';
import '../domain/group.dart';
import '../domain/group_currency.dart';
import '../domain/refusal.dart';
import '../l10n/app_localizations.dart';
import 'currency_panel.dart';
import 'form_page.dart';
import 'group_screen.dart';
import 'participant_dot.dart';
import 'saved_data.dart';

class NewGroupScreen extends StatefulWidget {
  const NewGroupScreen({super.key, required this.savedData});

  final SavedData savedData;

  @override
  State<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _ParticipantField {
  _ParticipantField([String name = ''])
    : controller = TextEditingController(text: name);

  final TextEditingController controller;
  final focus = FocusNode();

  String get name => controller.text.trim();

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}

class _NewGroupScreenState extends State<NewGroupScreen> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  late final _participants = [
    _ParticipantField(widget.savedData.lastYouName ?? ''),
    _ParticipantField(),
    _ParticipantField(),
  ];
  var _firstIsYou = true;
  late final _regionCurrency = currencyUsedIn(
    WidgetsBinding.instance.platformDispatcher.locale.countryCode,
  );
  late GroupCurrency _currency = switch (_regionCurrency) {
    final currency? => currency.forGroup,
    null => noCurrency,
  };

  late final List<Object?> _contentAtStart;
  var _isNameMissing = false;
  _ParticipantField? _repeatedParticipant;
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

  List<Object?> get _content => [
    _name.text.trim(),
    _currency,
    _firstIsYou,
    for (final participant in _participants)
      if (participant.name.isNotEmpty) participant.name,
  ];

  void _change([VoidCallback? change]) => setState(() {
    change?.call();
    _isNameMissing = false;
    _repeatedParticipant = null;
    _hasSaveFailed = false;
  });

  void _addParticipant() {
    final participant = _ParticipantField();
    _change(() => _participants.add(participant));
    participant.focus.requestFocus();
  }

  void _removeParticipant(_ParticipantField participant) {
    _change(() {
      if (participant == _participants.first) _firstIsYou = false;
      _participants.remove(participant);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => participant.dispose());
  }

  Future<void> _chooseCurrency() async {
    if (_isSaving) return;
    final choice = await showCurrencyPanel(
      context,
      chosenCode: _currency.code,
      regionCurrency: _regionCurrency,
    );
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
    for (final (position, participant) in _participants.indexed) {
      if (participant.name.isEmpty) continue;
      try {
        group = group.addParticipant(participant.name);
      } on ChangeRefusedException {
        setState(() => _repeatedParticipant = participant);
        participant.focus.requestFocus();
        return null;
      }
      if (position == 0 && _firstIsYou) {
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
    final secondaryTextStyle = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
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
          _CurrencyField(currency: _currency, onTap: _chooseCurrency),
          const SizedBox(height: 24),
          Text(texts.participants, style: secondaryTextStyle),
          const SizedBox(height: 8),
          for (final (position, participant) in _participants.indexed)
            _ParticipantRow(
              key: ObjectKey(participant),
              participant: participant,
              position: position,
              label: position == 0 && _firstIsYou
                  ? texts.yourName
                  : texts.participantName,
              problem: participant == _repeatedParticipant
                  ? texts.nameRepeated
                  : null,
              onChanged: _change,
              onSubmitted: position + 1 < _participants.length
                  ? _participants[position + 1].focus.requestFocus
                  : null,
              onRemoved: () => _removeParticipant(participant),
            ),
          TextButton.icon(
            onPressed: _addParticipant,
            icon: const Icon(Icons.add),
            label: Text(texts.addParticipant),
          ),
          const SizedBox(height: 8),
          Text(
            _firstIsYou ? texts.firstParticipantIsYou : texts.youAreNotInGroup,
            style: secondaryTextStyle,
          ),
        ],
      ),
    );
  }
}

class _CurrencyField extends StatefulWidget {
  const _CurrencyField({required this.currency, required this.onTap});

  final GroupCurrency currency;
  final VoidCallback onTap;

  @override
  State<_CurrencyField> createState() => _CurrencyFieldState();
}

class _CurrencyFieldState extends State<_CurrencyField> {
  var _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final code = widget.currency.code;
    final texts = AppLocalizations.of(context);
    final listed = currencyWithCode(code);
    final typed = listed == null ? code : null;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (isFocused) => setState(() => _isFocused = isFocused),
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            isFocused: _isFocused,
            decoration: InputDecoration(
              labelText: texts.currency,
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            child: DefaultTextStyle.merge(
              style: Theme.of(context).textTheme.bodyLarge,
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        listed?.nameIn(texts.localeName) ??
                            (typed == null
                                ? texts.noCurrency
                                : texts.typedCurrency),
                      ),
                    ),
                    if (listed?.symbolAndCode ?? typed case final symbol?)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth * .4,
                        ),
                        child: Text(
                          symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ParticipantRow extends StatelessWidget {
  const _ParticipantRow({
    super.key,
    required this.participant,
    required this.position,
    required this.label,
    required this.problem,
    required this.onChanged,
    required this.onSubmitted,
    required this.onRemoved,
  });

  final _ParticipantField participant;
  final int position;
  final String label;
  final String? problem;
  final VoidCallback onChanged;
  final VoidCallback? onSubmitted;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          ParticipantDot(name: participant.name, position: position),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: participant.controller,
              focusNode: participant.focus,
              textCapitalization: TextCapitalization.words,
              textInputAction: onSubmitted == null
                  ? TextInputAction.done
                  : TextInputAction.next,
              onChanged: (_) => onChanged(),
              onEditingComplete: onSubmitted,
              decoration: InputDecoration(labelText: label, errorText: problem),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: onRemoved,
            tooltip: participant.name.isEmpty
                ? texts.removeParticipant
                : texts.removeNamedParticipant(participant.name),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}
