import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

class YouButton extends StatelessWidget {
  const YouButton({
    super.key,
    required this.name,
    required this.isYou,
    required this.onChanged,
  });

  final String name;
  final bool isYou;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(
        texts.you,
        semanticsLabel: name.isEmpty ? null : texts.youNamed(name),
      ),
      labelStyle: TextStyle(
        color: isYou ? colors.onPrimary : colors.onSurfaceVariant,
      ),
      selected: isYou,
      onSelected: onChanged,
    );
  }
}
