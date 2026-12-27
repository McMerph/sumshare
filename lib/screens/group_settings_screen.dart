import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/refusal.dart';
import '../l10n/app_localizations.dart';
import 'ask_to_archive.dart';
import 'ask_to_continue.dart';
import 'ask_to_delete_group.dart';
import 'confirm_conversion.dart';
import 'group_button.dart';
import 'group_form.dart';
import 'save_and_close.dart';
import 'saved_data.dart';
import 'shown_date.dart';
import 'typed_group.dart';
import 'typed_participant.dart';

enum _Problem { notSaved, notDeleted, archiveNeedsSaving }

class GroupSettingsScreen extends StatefulWidget {
  const GroupSettingsScreen({
    super.key,
    required this.savedData,
    required this.groupId,
    this.addsParticipant = false,
    required this.onDeleted,
    required this.onContinue,
  });

  final SavedData savedData;
  final int groupId;
  final bool addsParticipant;
  final VoidCallback onDeleted;

  final void Function(int withoutId, {required String archiveNote}) onContinue;

  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {
  late final _typed = TypedGroup(_latestGroup);
  _Problem? _problem;
  var _isSaving = false;

  Group get _latestGroup => widget.savedData.groupWithId(widget.groupId);

  @override
  void initState() {
    super.initState();
    if (widget.addsParticipant) {
      _typed.addParticipant();
      _typed.participants.last.focus.requestFocus();
    }
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _change([VoidCallback? change]) => setState(() {
    change?.call();
    _typed.update();
    _problem = null;
  });

  bool _isInUse(TypedParticipant participant) => switch (participant.savedId) {
    null => false,
    final savedId =>
      _typed.start.isInRecords(savedId) ||
          _typed.startingBalances.balanceOf(participant) != 0,
  };

  bool _cannotRemoveYet(TypedParticipant participant) =>
      _typed.hasChanges && _isInUse(participant);

  Future<void> _removeParticipant(TypedParticipant participant) async {
    if (!_isInUse(participant)) {
      _change(() => _typed.removeParticipant(participant));
      return;
    }
    _change();
    final group = _latestGroup;
    if (_typed.hasChanges || group.participants.length == 1) {
      setState(
        () => _typed.participantProblem = (
          participant: participant,
          reason: RefusalReason.participantInUse,
        ),
      );
      return;
    }
    final withoutId = participant.savedId!;
    final note = await askToContinue(
      context,
      group: group,
      withoutId: withoutId,
    );
    if (note == null || !mounted || _isSaving) return;
    Navigator.of(context).pop();
    widget.onContinue(withoutId, archiveNote: note);
  }

  Future<void> _save() async {
    if (_isSaving) return;
    _change();
    final checked = _typed.check(_latestGroup);
    if (checked == null) return;
    final texts = AppLocalizations.of(context);
    final converts = await confirmConversion(
      context,
      checked.unconverted,
      typed: _typed,
    );
    if (!converts || !mounted || _isSaving) return;
    await _saveAndClose(checked.converted, message: texts.groupSaved);
  }

  Future<void> _archive() async {
    if (_isSaving) return;
    _change();
    if (_typed.hasChanges) {
      setState(() => _problem = _Problem.archiveNeedsSaving);
      return;
    }
    final texts = AppLocalizations.of(context);
    final group = _latestGroup;
    final note = await askToArchive(context, group);
    if (note == null || !mounted || _isSaving) return;
    await _saveAndClose(
      group.archive(on: today, note: note),
      message: texts.groupArchived,
    );
  }

  Future<void> _saveAndClose(Group group, {required String message}) async {
    setState(() => _isSaving = true);
    final isSaved = await saveAndClose(
      context,
      savedData: widget.savedData,
      group: group,
      message: message,
    );
    if (isSaved || !mounted) return;
    setState(() {
      _problem = _Problem.notSaved;
      _isSaving = false;
    });
  }

  Future<void> _delete() async {
    final deletes = await askToDeleteGroup(context, _latestGroup);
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
    return GroupForm(
      typed: _typed,
      title: texts.groupSettings,
      saveLabel: texts.save,
      onSave: _save,
      isSaving: _isSaving,
      discardQuestion: texts.discardChanges,
      problem: switch (_problem) {
        _Problem.notSaved => texts.groupNotSaved,
        _Problem.notDeleted => texts.groupNotDeleted,
        _Problem.archiveNeedsSaving || null => null,
      },
      onChanged: _change,
      onRemove: _removeParticipant,
      cannotRemoveYet: _cannotRemoveYet,
      buttons: [
        GroupButton(
          label: texts.archiveGroup,
          onPressed: _archive,
          looksDisabled: _typed.hasChanges,
          problem: _problem == _Problem.archiveNeedsSaving
              ? texts.saveChangesFirst
              : null,
        ),
        GroupButton(
          label: texts.deleteGroup,
          onPressed: _delete,
          isDestructive: true,
        ),
      ],
    );
  }
}
