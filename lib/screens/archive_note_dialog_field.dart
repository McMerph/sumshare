import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'default_archive_note.dart';
import 'shown_date.dart';

class ArchiveNoteDialogField extends StatelessWidget {
  const ArchiveNoteDialogField({super.key, required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final defaultNote = defaultArchiveNote(today, texts);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TextFormField(
        initialValue: defaultNote,
        minLines: 1,
        maxLines: 4,
        keyboardType: TextInputType.text,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onChanged: (typed) =>
            onChanged(typed.trim() == defaultNote ? '' : typed),
        decoration: InputDecoration(labelText: texts.archiveNote),
      ),
    );
  }
}
