import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'steady_chip.dart';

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
    return SteadyChip(
      label: texts.you,
      semanticsLabel: name.isEmpty ? null : texts.youNamed(name),
      isSelected: isYou,
      onChanged: onChanged,
    );
  }
}
