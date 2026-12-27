import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'typed_archive_note.dart';

class ArchiveNoteField extends StatefulWidget {
  const ArchiveNoteField({
    super.key,
    required this.note,
    required this.typed,
    required this.onSave,
    this.problem,
  });

  final String note;
  final TypedArchiveNote typed;

  final Future<bool> Function(String note) onSave;
  final String? problem;

  @override
  State<ArchiveNoteField> createState() => _ArchiveNoteFieldState();
}

class _ArchiveNoteFieldState extends State<ArchiveNoteField> {
  final _noteFocus = FocusNode();

  @override
  void dispose() {
    _noteFocus.dispose();
    super.dispose();
  }

  void _stop() {
    widget.typed.stop();
    _noteFocus.requestFocus();
  }

  Future<void> _save() async {
    final isSaved = await widget.onSave(widget.typed.controller.text.trim());
    if (isSaved && mounted) _stop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.typed,
    builder: (context, _) => widget.typed.isEditing ? _field() : _shownNote(),
  );

  Widget _shownNote() => ListTile(
    focusNode: _noteFocus,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    title: Text(widget.note),
    trailing: Icon(
      Icons.edit_outlined,
      size: 20,
      semanticLabel: AppLocalizations.of(context).changeArchiveNote,
    ),
    onTap: () => widget.typed.start(widget.note),
  );

  Widget _field() {
    final texts = AppLocalizations.of(context);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _stop},
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          TextField(
            controller: widget.typed.controller,
            focusNode: widget.typed.focus,
            minLines: 1,
            maxLines: 4,
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            // onSubmitted would also take the focus away when saving fails.
            onEditingComplete: _save,
            decoration: InputDecoration(
              labelText: texts.archiveNote,
              errorText: widget.problem,
            ),
          ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton(onPressed: _stop, child: Text(texts.cancel)),
              FilledButton(onPressed: _save, child: Text(texts.save)),
            ],
          ),
        ],
      ),
    );
  }
}
