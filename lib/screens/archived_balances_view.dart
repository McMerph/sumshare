import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../l10n/app_localizations.dart';
import 'archive_note_field.dart';
import 'ask_to_delete_group.dart';
import 'default_archive_note.dart';
import 'group_button.dart';
import 'keyboard_list.dart';
import 'participant_balance_tile.dart';
import 'saved_data.dart';
import 'typed_archive_note.dart';

enum _Problem { noteNotSaved, notUnarchived, notDeleted }

class ArchivedBalancesView extends StatefulWidget {
  const ArchivedBalancesView({
    super.key,
    required this.savedData,
    required this.group,
    required this.typedNote,
    required this.onDeleted,
  });

  final SavedData savedData;
  final Group group;
  final TypedArchiveNote typedNote;
  final VoidCallback onDeleted;

  @override
  State<ArchivedBalancesView> createState() => _ArchivedBalancesViewState();
}

class _ArchivedBalancesViewState extends State<ArchivedBalancesView> {
  _Problem? _problem;
  var _isSaving = false;

  @override
  void initState() {
    super.initState();
    widget.typedNote.addListener(_clearProblem);
  }

  @override
  void dispose() {
    widget.typedNote.removeListener(_clearProblem);
    super.dispose();
  }

  void _clearProblem() {
    if (_problem != null) setState(() => _problem = null);
  }

  Future<bool> _try(
    Future<void> Function() save, {
    required _Problem otherwise,
  }) async {
    if (_isSaving) return false;
    setState(() {
      _problem = null;
      _isSaving = true;
    });
    var isSaved = true;
    try {
      await save();
    } on Exception {
      isSaved = false;
    }
    if (mounted) {
      setState(() {
        _problem = isSaved ? null : otherwise;
        _isSaving = false;
      });
    }
    return isSaved;
  }

  Future<bool> _saveNote(String typed) async {
    final note = typed == _defaultNote ? '' : typed;
    if (note == widget.group.archiveNote) return true;
    return _try(
      () => widget.savedData.saveGroup(widget.group.changeArchiveNote(note)),
      otherwise: _Problem.noteNotSaved,
    );
  }

  Future<void> _unarchive() async {
    final typedNote = widget.typedNote;
    final isSaved = await _try(
      () => widget.savedData.saveGroup(widget.group.unarchive()),
      otherwise: _Problem.notUnarchived,
    );
    if (isSaved) typedNote.stop();
  }

  Future<void> _delete() async {
    if (!await askToDeleteGroup(context, widget.group) || !mounted) return;
    final isDeleted = await _try(
      () => widget.savedData.deleteGroup(widget.group.id),
      otherwise: _Problem.notDeleted,
    );
    if (isDeleted && mounted) widget.onDeleted();
  }

  String get _defaultNote => defaultArchiveNote(
    widget.group.archivedOn!,
    AppLocalizations.of(context),
  );

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final group = widget.group;
    return KeyboardList(
      autofocus: true,
      padding: const EdgeInsets.only(top: 14, bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: ArchiveNoteField(
            note: group.archiveNote.isEmpty ? _defaultNote : group.archiveNote,
            typed: widget.typedNote,
            onSave: _saveNote,
            problem: _problem == _Problem.noteNotSaved
                ? texts.groupNotSaved
                : null,
          ),
        ),
        for (final participant in group.participants)
          ParticipantBalanceTile(
            group: group,
            participant: participant,
            showsStart: true,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GroupButton(
                label: texts.unarchive,
                onPressed: _unarchive,
                problem: _problem == _Problem.notUnarchived
                    ? texts.groupNotSaved
                    : null,
              ),
              GroupButton(
                label: texts.deleteGroup,
                onPressed: _delete,
                isDestructive: true,
                problem: _problem == _Problem.notDeleted
                    ? texts.groupNotDeleted
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
