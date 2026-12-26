import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

class NoteField extends StatelessWidget {
  const NoteField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: 1,
    maxLines: 4,
    keyboardType: TextInputType.text,
    textCapitalization: TextCapitalization.sentences,
    textInputAction: TextInputAction.done,
    onChanged: (_) => onChanged(),
    decoration: InputDecoration(labelText: AppLocalizations.of(context).note),
  );
}
